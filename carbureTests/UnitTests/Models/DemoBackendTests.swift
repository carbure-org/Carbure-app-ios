//
//  DemoBackendTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 17/10/2026.
//

import XCTest
@testable import carbure

final class DemoBackendTests: XCTestCase {

    // MARK: - Golden Values (shared with the Android app's DemoBackendTest)

    private enum Golden {
        static let count = 35
        static let sum = -78.35
        static let head = "202609031;2026-09-29;CB KIABI;-75.07|202609030;2026-09-29;CB KIABI;-66.82|"
            + "202609016;2026-09-29;CB PAUL;-4.27|202609015;2026-09-26;CB CARREFOUR MARKET;-47.59"
        static let plannedBudget = 2_530.0
    }

    // MARK: - Helpers

    private let september = DemoBackendTests.date(2026, 9, 1)
    private let october = DemoBackendTests.date(2026, 10, 1)

    private static func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        let components = DateComponents(year: year, month: month, day: day, hour: 12)
        return Calendar(identifier: .gregorian).date(from: components) ?? Date()
    }

    private func backend(french: Bool = true) -> DemoBackend {
        DemoBackend(today: { Self.date(2026, 10, 17) }, french: { french })
    }

    // MARK: - Generation Tests

    func testRandomGenerator_MatchesReferenceSequenceSharedWithAndroid() {
        var random = DemoRandom(seed: 202609)
        XCTAssertEqual((0..<5).map { _ in random.nextInt(1, 8) }, [7, 6, 8, 5, 4])
    }

    func testTransactions_AreIdenticalToTheAndroidApp() {
        let transactions = backend().transactions(for: september)
        let head = transactions.prefix(4).map { "\($0.id);\($0.rdate);\($0.label);\($0.amount)" }.joined(separator: "|")

        XCTAssertEqual(transactions.count, Golden.count)
        XCTAssertEqual(transactions.reduce(0) { $0 + $1.amount }, Golden.sum, accuracy: 0.001)
        XCTAssertEqual(head, Golden.head)
        XCTAssertEqual(transactions, backend().transactions(for: september))
    }

    func testTransactions_FutureMonthsAreEmptyAndCurrentMonthStopsToday() {
        let backend = backend()
        XCTAssertTrue(backend.transactions(for: Self.date(2026, 11, 1)).isEmpty)
        XCTAssertTrue(backend.transactions(for: october).allSatisfy { $0.rdate <= "2026-10-17" })
    }

    func testTransactions_OnlyRecentAndUncategorisedAreLeftToPoint() {
        let transactions = backend().transactions(for: october)
        let uncategorized = DemoBackend.Ids.uncategorized
        XCTAssertTrue(transactions.filter { $0.rdate < "2026-10-14" && $0.category != uncategorized }.allSatisfy(\.isPointed))
        XCTAssertFalse(transactions.filter { $0.category == uncategorized }.contains(where: \.isPointed))
    }

    // MARK: - Budget & Insight Tests

    func testBudgets_AddUpTheSpendingOfTheCategoryAndItsChildren() {
        let backend = backend()
        let food = backend.budgets(for: september, parent: 0).first { $0.id == DemoBackend.Ids.food }
        let children = backend.budgets(for: september, parent: DemoBackend.Ids.food)

        XCTAssertEqual(food?.consummed ?? 0, children.reduce(0) { $0 + $1.consummed }, accuracy: 0.01)
        XCTAssertEqual(food?.budget, 650)
        XCTAssertEqual(food?.progress ?? 0, (food?.consummed ?? 0) / 650 * 100, accuracy: 0.01)
    }

    func testBudgets_IncomeCategoriesHaveNoBudgetLine() {
        XCTAssertFalse(backend().budgets(for: september, parent: 0).contains { $0.id == DemoBackend.Ids.income })
    }

    func testInsights_SummariseTheMonthLikeTheStarterInsights() {
        let backend = backend()
        let transactions = backend.transactions(for: september)
        let insights = backend.insights(for: september)
        let credit = transactions.filter { $0.amount > 0 }.reduce(0) { $0 + $1.amount }
        let debit = transactions.filter { $0.amount < 0 }.reduce(0) { $0 + $1.amount }

        XCTAssertEqual(insights.map(\.name), ["Dépenses", "Revenus", "Reste du mois", "Non catégorisé", "Non vérifié", "Plus grosse dépense"])
        XCTAssertEqual(insights[0].amount, debit, accuracy: 0.01)
        XCTAssertEqual(insights[1].amount, credit, accuracy: 0.01)
        XCTAssertEqual(insights[2].amount, Golden.sum, accuracy: 0.01)
        XCTAssertEqual(insights[0].icon, "trending_down")
    }

    func testTrends_GiveTheTotalsOfEachMonth() {
        let backend = backend()
        let trends = backend.trends(months: 2, offset: 1)
        let transactions = backend.transactions(for: september)

        XCTAssertEqual(trends.map(\.month), ["2026-08", "2026-09"])
        XCTAssertEqual(trends[1].planned, Golden.plannedBudget)
        XCTAssertEqual(trends[1].credit - trends[1].debit, transactions.reduce(0) { $0 + $1.amount }, accuracy: 0.01)
    }

    // MARK: - Session Tests

    func testChanges_AreKeptUntilTheDemoIsReset() throws {
        let backend = backend()
        let unpointed = try XCTUnwrap(backend.transactions(for: october).first { !$0.isPointed })

        backend.updateCategory(id: unpointed.id, categoryId: DemoBackend.Ids.groceries)
        backend.setBudget(for: october, categoryId: DemoBackend.Ids.food, amount: 900)

        let updated = backend.transactions(for: october).first { $0.id == unpointed.id }
        XCTAssertEqual(updated?.category, DemoBackend.Ids.groceries)
        XCTAssertEqual(updated?.isPointed, true)
        XCTAssertEqual(backend.budgets(for: october, parent: 0).first { $0.id == DemoBackend.Ids.food }?.budget, 900)

        backend.reset()
        XCTAssertEqual(backend.transactions(for: october).first { $0.id == unpointed.id }, unpointed)
    }

    func testCategories_NamesFollowTheLanguage() {
        XCTAssertEqual(backend(french: true).categories().first { $0.id == DemoBackend.Ids.food }?.name, "Alimentation")
        XCTAssertEqual(backend(french: false).categories().first { $0.id == DemoBackend.Ids.food }?.name, "Food")
    }
}
