//
//  Budget.swift
//  carbure
//
//  Created by Ludovic Toinel on 30/10/2023.
//

import Foundation

/// Data model representing a budget for a category.
///
/// Fields: id (category id), budget amount, consummed, progress ratio, etc.
/**
 * The Budget model - Pure data structure
 */
struct Budget: Codable, Identifiable, Hashable {
    
    // MARK: - Properties
    
    let id: Int
    let name: String
    var budget: Double
    let consummed: Double
    let progress: Double
    /// Signed sum of the transactions of the month, positive when the refunds exceed the
    /// expenses; servers older than 1.14.0 do not send it.
    var net: Double?
    /// Type of the category: `DEBIT`, `CREDIT` (income) or `HORS-BUDGET`.
    var type: String?
    /// `own` for an amount of its own, `children` for the sum of the budgets of its
    /// sub-categories.
    var budget_mode: String?
    /// Number of sub-categories.
    var children: Int?
    /// Sum of the budgets of the sub-categories.
    var children_budget: Double?
    /// Reminder of what the budget covers, nil without one (and before Carbure 1.13).
    var note: String?
    /// True for the transactions put on a parent category itself rather than on one of its
    /// sub-categories: no budget, and `id` is the one of the parent.
    var own: Bool?

    // MARK: - Constants

    private enum Constants {
        static let percent: Double = 100
        /// Consumption (in % of the budget) up to which an overrun is small.
        static let toleratedProgress: Double = 105
        static let incomeType = "CREDIT"
        /// Mode of a budget that is the sum of those of its sub-categories.
        static let childrenMode = "children"
    }
    
    // MARK: - Computed Properties
    
    /// Remaining budget amount
    var remaining: Double {
        budget - consummed
    }
    
    /// Whether this is the item of the transactions put on a parent category itself.
    var isOwn: Bool { own == true }

    /// Nothing spent this month on the parent category `parent` itself.
    static func emptyOwn(of parent: Budget) -> Budget {
        Budget(id: parent.id, name: parent.name, budget: 0, consummed: 0, progress: 0, type: parent.type, own: true)
    }

    /// Whether `budget` is the sum of the budgets of the sub-categories, not an amount of its own.
    var isSumOfChildren: Bool {
        budget_mode == Constants.childrenMode
    }

    /// Check if budget is exceeded: only a defined budget can be (none: no overspending)
    var isExceeded: Bool {
        budget > 0 && consummed > budget
    }
    
    /// Whether the budget holds, nil without a budget: there is nothing to judge.
    var status: BudgetStatus? {
        guard budget > 0 else { return nil }
        guard isExceeded else { return .within }
        let isSmall = consummed * Constants.percent <= budget * Constants.toleratedProgress
        return isSmall ? .slightlyOver : .over
    }

    /// What was spent, with its sign: negative for an expense, positive for an income or
    /// when the refunds of the month exceed the expenses. Without `net`, the direction is
    /// the one of the type of the category.
    var signedConsumed: Double {
        net ?? (type == Constants.incomeType ? consummed : 0 - consummed)
    }
}

/// Whether a defined budget holds.
enum BudgetStatus {
    /// Up to 100 % of the budget.
    case within
    /// Over by 5 % of the budget at most.
    case slightlyOver
    /// Over by more than 5 % of the budget.
    case over
}
