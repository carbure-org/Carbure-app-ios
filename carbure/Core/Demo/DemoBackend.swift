//
//  DemoBackend.swift
//  carbure
//
//  Created by Ludovic Toinel on 17/10/2026.
//

import Foundation

// MARK: - Demo Backend

/// Fake Carbure server used by the demo mode: generates a plausible household budget for any
/// month and keeps the user's changes in memory until the demo session ends.
///
/// The generation is deterministic and mirrored by the Android app (`DemoBackend.kt`): both
/// platforms show the same figures. Any change to the random draws must be made on both sides.
final class DemoBackend: @unchecked Sendable {

    // MARK: - Properties

    static let shared = DemoBackend()

    private let today: () -> Date
    private let french: () -> Bool
    private let lock = NSLock()

    private var pointedIds = Set<Int>()
    private var categoryOverrides = [Int: Int]()
    private var budgetOverrides = [BudgetKey: Double]()

    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }()

    // MARK: - Initialization

    init(
        today: @escaping () -> Date = Date.init,
        french: @escaping () -> Bool = { Locale.current.language.languageCode?.identifier == "fr" }
    ) {
        self.today = today
        self.french = french
    }

    // MARK: - Public API

    /// Forgets every change made during the previous demo session.
    func reset() {
        lock.withLock {
            pointedIds.removeAll()
            categoryOverrides.removeAll()
            budgetOverrides.removeAll()
        }
    }

    func categories() -> [Category] {
        let fr = french()
        return Self.categoryTable.map {
            Category(id: $0.id, name: $0.name(french: fr), parent_category: $0.parent, type: $0.type, icon: $0.icon, color: $0.color)
        }
    }

    func transactions(for date: Date) -> [Transaction] {
        lock.withLock { transactions(in: Self.month(of: date)) }
    }

    /// Budgets of the categories under `parent` (0 for the root categories).
    func budgets(for date: Date, parent: Int) -> [Budget] {
        lock.withLock { budgets(in: Self.month(of: date), parent: parent) }
    }

    /// Insights of the month, like the starter insights of a new server.
    func insights(for date: Date) -> [Insight] {
        lock.withLock {
            let fr = french()
            let transactions = transactions(in: Self.month(of: date))
            func total(_ isIncluded: (Transaction) -> Bool) -> Double {
                transactions.filter(isIncluded).reduce(0) { $0 + $1.amount }.roundedCents
            }
            let values: [Double] = [
                total { $0.amount < 0 },
                total { $0.amount > 0 },
                total { _ in true },
                total { $0.category == Ids.uncategorized },
                total { !$0.isPointed },
                transactions.map(\.amount).filter { $0 < 0 }.min() ?? 0
            ]
            return zip(Self.insightTable, values).enumerated().map { index, pair in
                Insight(id: index + 1, name: pair.0.name(french: fr), amount: pair.1, color: pair.0.color, icon: pair.0.icon)
            }
        }
    }

    /// Totals of `months` months, the last one `offset` months before the current one, oldest first.
    func trends(months: Int, offset: Int) -> [TrendRow] {
        lock.withLock {
            let now = Self.month(of: today())
            return (0..<max(0, months)).reversed().map { back in
                let month = now.adding(months: -(offset + back))
                let transactions = transactions(in: month)
                let debit = transactions.filter { $0.amount < 0 }.reduce(0) { $0 - $1.amount }.roundedCents
                let credit = transactions.filter { $0.amount > 0 }.reduce(0) { $0 + $1.amount }.roundedCents
                let planned = budgets(in: month, parent: 0).reduce(0) { $0 + $1.budget }
                return TrendRow(month: String(format: "%04d-%02d", month.year, month.month), debit: debit, credit: credit, planned: planned)
            }
        }
    }

    func pointTransaction(id: Int) {
        lock.withLock { _ = pointedIds.insert(id) }
    }

    func updateCategory(id: Int, categoryId: Int) {
        lock.withLock { categoryOverrides[id] = categoryId }
    }

    func setBudget(for date: Date, categoryId: Int, amount: Double) {
        lock.withLock { budgetOverrides[BudgetKey(month: Self.month(of: date), category: categoryId)] = amount }
    }

    // MARK: - Private Helpers

    private func transactions(in month: Month) -> [Transaction] {
        generate(month).map { transaction in
            var result = transaction
            let override = categoryOverrides[transaction.id]
            result.category = override ?? transaction.category
            let pointed = pointedIds.contains(transaction.id) || override != nil || transaction.isPointed
            result.pointed = pointed ? 1 : 0
            return result
        }
    }

    private func budgets(in month: Month, parent: Int) -> [Budget] {
        let fr = french()
        let transactions = transactions(in: month)
        return Self.categoryTable.filter { $0.parent == parent && $0.type == Self.debit }.map { category in
            let planned = budgetOverrides[BudgetKey(month: month, category: category.id)] ?? category.budget
            let consumed = transactions
                .filter { $0.amount < 0 && ($0.category == category.id || Self.parent(of: $0.category) == category.id) }
                .reduce(0) { $0 - $1.amount }
                .roundedCents
            return Budget(
                id: category.id,
                name: category.name(french: fr),
                budget: planned,
                consummed: consumed,
                progress: planned > 0 ? (consumed / planned * 100).roundedCents : 0
            )
        }
    }

    private static func parent(of categoryId: Int) -> Int {
        categoryTable.first { $0.id == categoryId }?.parent ?? 0
    }

    private static func month(of date: Date) -> Month {
        let components = calendar.dateComponents([.year, .month], from: date)
        return Month(year: components.year ?? 0, month: components.month ?? 1)
    }

    /// Transactions of `month`, newest first. Months after today are empty, and the current
    /// month stops at today. Past transactions are pointed, except the uncategorised ones.
    private func generate(_ month: Month) -> [Transaction] {
        let now = Self.calendar.dateComponents([.year, .month, .day], from: today())
        let current = Month(year: now.year ?? 0, month: now.month ?? 1)
        let todayDay = now.day ?? 1
        if month > current { return [] }

        var random = DemoRandom(seed: month.year * 100 + month.month)
        let days = month.numberOfDays(in: Self.calendar)
        let fr = french()
        var drafts = [Draft]()

        func fixed(_ category: Int, _ label: Label, day: Int, amount: Double, card: Bool = false) {
            drafts.append(Draft(category: category, label: label.text(french: fr), day: min(day, days), amount: amount, card: card))
        }

        func variable(_ category: Int, _ labels: [Label], count: Int, min: Double, max: Double, sign: Double = -1) {
            for _ in 0..<count {
                let label = labels[random.nextInt(0, labels.count - 1)]
                let day = random.nextInt(1, days)
                let amount = sign * random.nextDouble(min, max).roundedCents
                drafts.append(Draft(category: category, label: label.text(french: fr), day: day, amount: amount, card: true))
            }
        }

        let winter = Generation.winterMonths.contains(month.month)
        let summer = Generation.summerMonths.contains(month.month)

        fixed(Ids.salary, Labels.salary, day: 1, amount: 3_150)
        if Generation.bonusMonths.contains(month.month) { fixed(Ids.salary, Labels.bonus, day: 1, amount: 1_200) }
        fixed(Ids.rent, Labels.rent, day: 5, amount: -950)
        let energy = winter ? random.nextDouble(110, 150) : random.nextDouble(55, 80)
        fixed(Ids.energy, Labels.energy, day: 10, amount: -energy.roundedCents)
        fixed(Ids.internet, Labels.internet, day: 12, amount: -39.99)
        fixed(Ids.internet, Labels.mobile, day: 14, amount: -15.99)
        fixed(Ids.subscriptions, Labels.netflix, day: 3, amount: -13.49, card: true)
        fixed(Ids.subscriptions, Labels.spotify, day: 20, amount: -10.99, card: true)
        fixed(Ids.publicTransport, Labels.transitPass, day: 2, amount: -86.40, card: true)
        variable(Ids.groceries, Labels.groceries, count: random.nextInt(6, 8), min: 35, max: 110)
        variable(Ids.bakery, Labels.bakery, count: random.nextInt(4, 8), min: 3, max: 12)
        variable(Ids.restaurants, Labels.restaurants, count: random.nextInt(2, 5), min: 15, max: 65)
        variable(Ids.fuel, Labels.fuel, count: random.nextInt(2, 3), min: 45, max: 80)
        variable(Ids.outings, Labels.outings, count: random.nextInt(1, 4) + (summer ? 2 : 0), min: 12, max: 60)
        let healthCount = random.nextInt(0, 2)
        variable(Ids.health, Labels.health, count: healthCount, min: 8, max: 45)
        variable(Ids.refunds, Labels.refund, count: healthCount, min: 5, max: 30, sign: 1)
        let clothingCount = random.nextInt(0, 2) + (Generation.salesMonths.contains(month.month) ? 2 : 0)
        variable(Ids.clothing, Labels.clothing, count: clothingCount, min: 25, max: 90)
        variable(Ids.home, Labels.home, count: random.nextInt(0, 2), min: 15, max: 120)
        variable(Ids.uncategorized, Labels.uncategorized, count: random.nextInt(1, 2), min: 10, max: 60)
        let carRepair = random.nextUnit() < Generation.carRepairProbability
        if carRepair { variable(Ids.transport, Labels.carRepair, count: 1, min: 450, max: 1_100) }
        if month.month == Generation.vacationMonth { fixed(Ids.leisure, Labels.vacation, day: 12, amount: -1_450, card: true) }
        if month.month == Generation.giftsMonth { fixed(Ids.shopping, Labels.gifts, day: 18, amount: -680, card: true) }

        let isCurrent = month == current
        let idBase = (month.year * 100 + month.month) * Generation.idMonthFactor
        return drafts.enumerated()
            .filter { !isCurrent || $0.element.day <= todayDay }
            .map { index, draft in
                let settled = !isCurrent || draft.day <= todayDay - Generation.unpointedRecentDays
                let pointed = settled && draft.category != Ids.uncategorized
                return Transaction(
                    id: idBase + index,
                    date: String(format: "%04d-%02d-%02d", month.year, month.month, draft.day),
                    rdate: String(format: "%04d-%02d-%02d", month.year, month.month, draft.day),
                    type: 0,
                    label: draft.label,
                    category: draft.category,
                    amount: draft.amount,
                    card: draft.card ? Generation.card : "",
                    pointed: pointed ? 1 : 0
                )
            }
            .sorted { $0.rdate != $1.rdate ? $0.rdate > $1.rdate : $0.id > $1.id }
    }
}

// MARK: - Supporting Types

private extension DemoBackend {

    struct Month: Hashable, Comparable {
        let year: Int
        let month: Int

        static func < (lhs: Month, rhs: Month) -> Bool {
            (lhs.year, lhs.month) < (rhs.year, rhs.month)
        }

        func adding(months: Int) -> Month {
            let index = year * 12 + (month - 1) + months
            return Month(year: index / 12, month: index % 12 + 1)
        }

        func numberOfDays(in calendar: Calendar) -> Int {
            let date = calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? Date()
            return calendar.range(of: .day, in: .month, for: date)?.count ?? 30
        }
    }

    struct BudgetKey: Hashable {
        let month: Month
        let category: Int
    }

    struct Draft {
        let category: Int
        let label: String
        let day: Int
        let amount: Double
        let card: Bool
    }

    struct Label {
        let fr: String
        let en: String

        init(_ fr: String, _ en: String? = nil) {
            self.fr = fr
            self.en = en ?? fr
        }

        func text(french: Bool) -> String { french ? fr : en }
    }

    struct DemoCategory {
        let id: Int
        let fr: String
        let en: String
        let parent: Int
        let icon: String
        let color: String
        var budget: Double = 0
        var type: String = DemoBackend.debit

        func name(french: Bool) -> String { french ? fr : en }
    }

    struct DemoInsight {
        let fr: String
        let en: String
        let color: String
        let icon: String

        func name(french: Bool) -> String { french ? fr : en }
    }

    static let insightTable = [
        DemoInsight(fr: "Dépenses", en: "Expenses", color: "red", icon: "trending_down"),
        DemoInsight(fr: "Revenus", en: "Income", color: "green", icon: "trending_up"),
        DemoInsight(fr: "Reste du mois", en: "Left this month", color: "blue", icon: "account_balance_wallet"),
        DemoInsight(fr: "Non catégorisé", en: "Uncategorized", color: "orange", icon: "warning"),
        DemoInsight(fr: "Non vérifié", en: "Unchecked", color: "amber", icon: "receipt_long"),
        DemoInsight(fr: "Plus grosse dépense", en: "Largest expense", color: "pink", icon: "credit_card")
    ]

    enum Generation {
        static let card = "CB *4242"
        static let idMonthFactor = 1_000
        static let unpointedRecentDays = 3
        static let winterMonths: Set = [1, 2, 3, 11, 12]
        static let summerMonths: Set = [7, 8]
        static let salesMonths: Set = [1, 7, 12]
        static let bonusMonths: Set = [6, 12]
        static let vacationMonth = 7
        static let giftsMonth = 12
        static let carRepairProbability = 0.2
    }

    enum Labels {
        static let salary = Label("VIR SALAIRE ACME SAS", "SALARY ACME LTD")
        static let bonus = Label("VIR PRIME ACME SAS", "BONUS ACME LTD")
        static let rent = Label("PRLV LOYER IMMO GESTION", "RENT IMMO MANAGEMENT")
        static let energy = Label("PRLV EDF", "EDF ELECTRICITY")
        static let internet = Label("PRLV BOX INTERNET", "HOME BROADBAND")
        static let mobile = Label("PRLV FORFAIT MOBILE", "MOBILE PLAN")
        static let netflix = Label("CB NETFLIX.COM", "NETFLIX.COM")
        static let spotify = Label("CB SPOTIFY", "SPOTIFY")
        static let transitPass = Label("CB NAVIGO MENSUEL", "MONTHLY TRANSIT PASS")
        static let groceries = [Label("CB CARREFOUR MARKET", "CARREFOUR MARKET"), Label("CB E.LECLERC", "E.LECLERC"), Label("CB MONOPRIX", "MONOPRIX"), Label("CB BIOCOOP", "BIOCOOP")]
        static let bakery = [Label("CB BOULANGERIE DU COIN", "CORNER BAKERY"), Label("CB PAUL", "PAUL BAKERY")]
        static let restaurants = [Label("CB LE PETIT BISTROT", "LE PETIT BISTROT"), Label("CB SUSHI SHOP", "SUSHI SHOP"), Label("CB PIZZERIA NAPOLI", "PIZZERIA NAPOLI"), Label("CB BURGER & CO", "BURGER & CO")]
        static let fuel = [Label("CB TOTALENERGIES", "TOTALENERGIES"), Label("CB ESSO", "ESSO")]
        static let outings = [Label("CB CINEMA PATHE", "PATHE CINEMA"), Label("CB FNAC SPECTACLES", "FNAC TICKETS"), Label("CB BOWLING CITY", "BOWLING CITY")]
        static let health = [Label("CB PHARMACIE CENTRALE", "CENTRAL PHARMACY"), Label("CB DR MARTIN", "DR MARTIN")]
        static let refund = [Label("VIR REMBOURSEMENT CPAM", "HEALTH INSURANCE REFUND")]
        static let clothing = [Label("CB ZARA", "ZARA"), Label("CB DECATHLON", "DECATHLON"), Label("CB KIABI", "KIABI")]
        static let home = [Label("CB IKEA", "IKEA"), Label("CB LEROY MERLIN", "LEROY MERLIN")]
        static let carRepair = [Label("CB GARAGE DU CENTRE", "CENTRAL GARAGE")]
        static let vacation = Label("CB AIRBNB VACANCES", "AIRBNB HOLIDAY")
        static let gifts = Label("CB CADEAUX FNAC", "FNAC GIFTS")
        static let uncategorized = [Label("CB AMAZON MARKETPLACE", "AMAZON MARKETPLACE"), Label("CB PAYPAL", "PAYPAL")]
    }
}

// MARK: - Category Table

extension DemoBackend {

    static let debit = "DEBIT"
    static let credit = "CREDIT"

    enum Ids {
        static let uncategorized = 0
        static let food = 1
        static let groceries = 11
        static let restaurants = 12
        static let bakery = 13
        static let housing = 2
        static let rent = 21
        static let energy = 22
        static let internet = 23
        static let transport = 3
        static let fuel = 31
        static let publicTransport = 32
        static let leisure = 4
        static let outings = 41
        static let subscriptions = 42
        static let health = 5
        static let shopping = 6
        static let clothing = 61
        static let home = 62
        static let income = 7
        static let salary = 71
        static let refunds = 72
    }

    private static let categoryTable: [DemoCategory] = [
        DemoCategory(id: Ids.food, fr: "Alimentation", en: "Food", parent: 0, icon: "cart.fill", color: "green", budget: 650),
        DemoCategory(id: Ids.groceries, fr: "Courses", en: "Groceries", parent: Ids.food, icon: "basket.fill", color: "green", budget: 450),
        DemoCategory(id: Ids.restaurants, fr: "Restaurants", en: "Restaurants", parent: Ids.food, icon: "fork.knife", color: "green", budget: 150),
        DemoCategory(id: Ids.bakery, fr: "Boulangerie", en: "Bakery", parent: Ids.food, icon: "birthday.cake.fill", color: "green", budget: 50),
        DemoCategory(id: Ids.housing, fr: "Logement", en: "Housing", parent: 0, icon: "house.fill", color: "blue", budget: 1_150),
        DemoCategory(id: Ids.rent, fr: "Loyer", en: "Rent", parent: Ids.housing, icon: "key.fill", color: "blue", budget: 950),
        DemoCategory(id: Ids.energy, fr: "Énergie", en: "Energy", parent: Ids.housing, icon: "bolt.fill", color: "blue", budget: 120),
        DemoCategory(id: Ids.internet, fr: "Internet & mobile", en: "Internet & phone", parent: Ids.housing, icon: "wifi", color: "blue", budget: 80),
        DemoCategory(id: Ids.transport, fr: "Transport", en: "Transport", parent: 0, icon: "car.fill", color: "orange", budget: 250),
        DemoCategory(id: Ids.fuel, fr: "Carburant", en: "Fuel", parent: Ids.transport, icon: "fuelpump.fill", color: "orange", budget: 160),
        DemoCategory(id: Ids.publicTransport, fr: "Transports en commun", en: "Public transport", parent: Ids.transport, icon: "tram.fill", color: "orange", budget: 90),
        DemoCategory(id: Ids.leisure, fr: "Loisirs", en: "Leisure", parent: 0, icon: "gamecontroller.fill", color: "purple", budget: 180),
        DemoCategory(id: Ids.outings, fr: "Sorties", en: "Outings", parent: Ids.leisure, icon: "ticket.fill", color: "purple", budget: 140),
        DemoCategory(id: Ids.subscriptions, fr: "Abonnements", en: "Subscriptions", parent: Ids.leisure, icon: "tv.fill", color: "purple", budget: 40),
        DemoCategory(id: Ids.health, fr: "Santé", en: "Health", parent: 0, icon: "heart.fill", color: "red", budget: 80),
        DemoCategory(id: Ids.shopping, fr: "Shopping", en: "Shopping", parent: 0, icon: "bag.fill", color: "pink", budget: 220),
        DemoCategory(id: Ids.clothing, fr: "Vêtements", en: "Clothing", parent: Ids.shopping, icon: "tshirt.fill", color: "pink", budget: 150),
        DemoCategory(id: Ids.home, fr: "Maison", en: "Home", parent: Ids.shopping, icon: "lightbulb.fill", color: "pink", budget: 70),
        DemoCategory(id: Ids.income, fr: "Revenus", en: "Income", parent: 0, icon: "banknote.fill", color: "mint", type: credit),
        DemoCategory(id: Ids.salary, fr: "Salaire", en: "Salary", parent: Ids.income, icon: "briefcase.fill", color: "mint", type: credit),
        DemoCategory(id: Ids.refunds, fr: "Remboursements", en: "Refunds", parent: Ids.income, icon: "arrow.left.arrow.right", color: "mint", type: credit)
    ]
}

// MARK: - Rounding

private extension Double {
    /// Half-up rounding to cents, identical to Kotlin's `roundToLong()` used on Android.
    var roundedCents: Double { (self * 100 + 0.5).rounded(.down) / 100 }
}

// MARK: - Random Generator

/// 32-bit linear congruential generator (Numerical Recipes constants). Chosen because it is
/// trivial to reproduce bit for bit in Kotlin, which keeps both apps' demo data identical.
struct DemoRandom {

    private enum Constants {
        static let multiplier: UInt64 = 1_664_525
        static let increment: UInt64 = 1_013_904_223
        static let mask: UInt64 = 0xFFFF_FFFF
        static let modulus = 4_294_967_296.0
    }

    private var state: UInt64

    init(seed: Int) {
        state = UInt64(truncatingIfNeeded: seed) & Constants.mask
    }

    /// Uniform in [0, 1).
    mutating func nextUnit() -> Double {
        state = (state &* Constants.multiplier &+ Constants.increment) & Constants.mask
        return Double(state) / Constants.modulus
    }

    mutating func nextDouble(_ min: Double, _ max: Double) -> Double {
        min + (max - min) * nextUnit()
    }

    /// Uniform in [min, max], both included.
    mutating func nextInt(_ min: Int, _ max: Int) -> Int {
        min + Int(nextUnit() * Double(max - min + 1))
    }
}
