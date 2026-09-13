//
//  MonthlyTrend.swift
//  carbure
//
//  Created by Ludovic Toinel on September 2026.
//

import Foundation

/// Aggregated figures for a single month, used by the trend screen.
///
/// Built from the `budget/insights` aggregate rows: the API is month-scoped, so one
/// value of this type corresponds to exactly one request.
struct MonthlyTrend: Identifiable, Hashable {

    // MARK: - Properties

    /// First day of the month the figures belong to.
    let month: Date
    /// Income reported by the `CREDIT` aggregate row.
    let credit: Double
    /// Amount allocated across budgets, from the `BUDGET-PLANIFIE` aggregate row.
    let plannedBudget: Double
    /// Amount actually spent, from the `DEBIT` aggregate row.
    let debit: Double

    // MARK: - Identifiable

    var id: Date { month }

    // MARK: - Computed Properties

    /// What was left at the end of the month.
    var balance: Double {
        credit - debit
    }

    /// Share of the planned budget that was consumed, `nil` when nothing was planned.
    var budgetUsage: Double? {
        guard plannedBudget > 0 else { return nil }
        return debit / plannedBudget
    }

    /// Whether spending went past what had been planned.
    var isOverBudget: Bool {
        plannedBudget > 0 && debit > plannedBudget
    }

    /// Whether the month carries no figures at all, e.g. before the account existed.
    var isEmpty: Bool {
        credit == 0 && plannedBudget == 0 && debit == 0
    }

    // MARK: - Initialization

    /// Build a month's figures from the insight rows returned for that month.
    init(month: Date, insights: [Insight]) {
        self.month = month
        self.credit = insights.amount(ofAggregate: Insight.AggregateName.credit)
        self.plannedBudget = insights.amount(ofAggregate: Insight.AggregateName.plannedBudget)
        self.debit = insights.amount(ofAggregate: Insight.AggregateName.debit)
    }

    /// Memberwise initializer, used by previews and tests.
    init(month: Date, credit: Double, plannedBudget: Double, debit: Double) {
        self.month = month
        self.credit = credit
        self.plannedBudget = plannedBudget
        self.debit = debit
    }
}
