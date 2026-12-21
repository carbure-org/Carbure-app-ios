//
//  NotificationSettings.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import Foundation

/// Channels of a kind of notification.
struct NotificationChannels: Codable, Equatable, Sendable {
    var push = true
    var email = false

    init(push: Bool = true, email: Bool = false) {
        self.push = push
        self.email = email
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        push = container.decodeLenientBool(forKey: .push) ?? true
        email = container.decodeLenientBool(forKey: .email) ?? false
    }
}

/// Budget alert threshold of a category, as a percentage of its budget.
struct CategoryThreshold: Codable, Equatable, Sendable {
    let category: Int
    let threshold: Int

    init(category: Int, threshold: Int) {
        self.category = category
        self.threshold = threshold
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        category = container.decodeLenientInt(forKey: .category) ?? 0
        threshold = container.decodeLenientInt(forKey: .threshold) ?? NotificationSettings.defaultBudgetThreshold
    }
}

/// A budget the alerts can watch: "Category › Subcategory" for a subcategory.
struct WatchableBudget: Decodable, Identifiable, Equatable, Sendable {
    let id: Int
    let name: String

    init(id: Int, name: String) {
        self.id = id
        self.name = name
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decodeLenientInt(forKey: .id) ?? 0
        name = container.decodeLenientString(forKey: .name)
    }

    private enum CodingKeys: String, CodingKey { case id, name }
}

/// Body of `GET user/notifications`. `budgetAll` and `budgetThresholds` are absent before
/// the server knows the thresholds of the categories: they are then neither shown nor sent.
struct NotificationSettings: Decodable, Equatable, Sendable {
    var preferences: [String: NotificationChannels] = [:]
    var smtp = false
    var address: String?
    var emailAvailable = false
    var pushAvailable = false
    var budgetThreshold = defaultBudgetThreshold
    /// Amount of a large expense; `nil` when its alert is disabled.
    var alertThreshold: Double?
    var budgetAll: Bool?
    var budgetThresholds: [CategoryThreshold]?
    var budgets: [WatchableBudget] = []

    static let push = "push"
    static let email = "email"
    static let expense = "expense"
    static let budget = "budget"
    static let insight = "insight"
    static let defaultBudgetThreshold = 100
    static let budgetThresholds = 50...200
    /// Kinds known by the app, in the order of the portal; a newer one is left to the portal.
    static let kinds = ["sync", "rule", expense, budget, insight, "scam", "balance"]

    private enum CodingKeys: String, CodingKey {
        case preferences, smtp, address, budgets
        case emailAvailable = "email_available"
        case pushAvailable = "push_available"
        case budgetThreshold = "budget_threshold"
        case alertThreshold = "alert_threshold"
        case budgetAll = "budget_all"
        case budgetThresholds = "budget_thresholds"
    }

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        preferences = (try? container.decodeIfPresent([String: NotificationChannels].self, forKey: .preferences)) ?? [:]
        smtp = container.decodeLenientBool(forKey: .smtp) ?? false
        address = container.decodeOptionalString(forKey: .address)
        emailAvailable = container.decodeLenientBool(forKey: .emailAvailable) ?? false
        pushAvailable = container.decodeLenientBool(forKey: .pushAvailable) ?? false
        budgetThreshold = container.decodeLenientInt(forKey: .budgetThreshold) ?? Self.defaultBudgetThreshold
        alertThreshold = container.decodeLenientDouble(forKey: .alertThreshold)
        budgetAll = container.decodeLenientBool(forKey: .budgetAll)
        budgetThresholds = try? container.decodeIfPresent([CategoryThreshold].self, forKey: .budgetThresholds)
        budgets = (try? container.decodeIfPresent([WatchableBudget].self, forKey: .budgets)) ?? []
    }

    /// The kinds of the server the app can name, in the order of the portal.
    var kinds: [String] { Self.kinds.filter { preferences[$0] != nil } }

    /// Whether the server has the thresholds of the categories.
    var hasCategoryThresholds: Bool { budgetAll != nil && budgetThresholds != nil }

    /// Name of the budget of `category`, or its number when it has no budget this month.
    func budgetName(_ category: Int) -> String {
        budgets.first { $0.id == category }?.name ?? "#\(category)"
    }

    /// The budgets that have no threshold of their own yet.
    var budgetsWithoutThreshold: [WatchableBudget] {
        budgets.filter { budget in !(budgetThresholds ?? []).contains { $0.category == budget.id } }
    }
}

/// Body of `PUT user/notifications`: only the settings sent change. `alertThreshold` is sent
/// as text, an empty one disabling the alert.
struct NotificationsUpdate: Encodable, Equatable, Sendable {
    var preferences: [String: [String: Bool]]?
    var budgetThreshold: Int?
    var alertThreshold: String?
    var budgetAll: Bool?
    var budgetThresholds: [CategoryThreshold]?
}

/// A threshold being typed: of the large expenses, of all the budgets, or of a category
/// (chosen in the editor when `nil`).
enum ThresholdEdit: Equatable, Identifiable, Sendable {
    case expense
    case budget
    case category(Int?)

    var id: String {
        switch self {
        case .expense: "expense"
        case .budget: "budget"
        case .category(let category): "category-\(category.map(String.init) ?? "new")"
        }
    }

    /// The amount typed for the large expenses, `nil` when it is not one; empty disables the alert.
    static func alertThreshold(of text: String) -> String? {
        let value = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        if value.isEmpty { return value }
        guard let amount = Double(value), amount > 0 else { return nil }
        return value
    }

    /// The percentage typed for a budget alert, `nil` when out of the range of the server.
    static func budgetThreshold(of text: String) -> Int? {
        guard let percent = Int(text.trimmingCharacters(in: .whitespaces)),
              NotificationSettings.budgetThresholds.contains(percent) else { return nil }
        return percent
    }
}
