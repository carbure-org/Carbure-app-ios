//
//  MonthlyTrend.swift
//  carbure
//
//  Created by Ludovic Toinel on September 2026.
//

import Foundation

/// Aggregated figures for a single month, used by the trend screen and the insights chart.
///
/// Built from a row of `GET budget/trends`, which excludes the off-budget categories
/// (internal transfers, savings) from the income and the spending.
struct MonthlyTrend: Identifiable, Hashable {

    // MARK: - Properties

    /// First day of the month the figures belong to.
    let month: Date
    /// Income of the month.
    let credit: Double
    /// Sum of the budgets of the root categories.
    let plannedBudget: Double
    /// Amount actually spent (positive).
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

    /// Build a month's figures from a row of `GET budget/trends`; `nil` when its month
    /// (`yyyy-MM`) cannot be read.
    init?(row: TrendRow, calendar: Calendar = .gregorian) {
        let parts = row.month.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 2,
              let month = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: 1)) else {
            return nil
        }
        self.month = month
        self.credit = row.credit
        self.plannedBudget = row.planned
        self.debit = row.debit
    }

    /// Memberwise initializer, used by previews and tests.
    init(month: Date, credit: Double, plannedBudget: Double, debit: Double) {
        self.month = month
        self.credit = credit
        self.plannedBudget = plannedBudget
        self.debit = debit
    }
}

// MARK: - Trend Row

/// A row of `GET budget/trends`: the totals of one month.
struct TrendRow: Codable, Hashable {

    // MARK: - Properties

    /// Month, `yyyy-MM`.
    let month: String
    /// Spending, off-budget categories excluded (positive).
    let debit: Double
    /// Income, off-budget categories excluded.
    let credit: Double
    /// Balance of the off-budget categories (e.g. transfers to the savings).
    let offBudget: Double
    /// Sum of the budgets of the root categories.
    let planned: Double
    /// Net amount put into the savings category.
    let savings: Double

    // MARK: - Initialization

    init(month: String, debit: Double, credit: Double, offBudget: Double = 0, planned: Double, savings: Double = 0) {
        self.month = month
        self.debit = debit
        self.credit = credit
        self.offBudget = offBudget
        self.planned = planned
        self.savings = savings
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        month = container.decodeLenientString(forKey: .month)
        debit = (try? container.decodeIfPresent(Double.self, forKey: .debit)) ?? 0
        credit = (try? container.decodeIfPresent(Double.self, forKey: .credit)) ?? 0
        offBudget = (try? container.decodeIfPresent(Double.self, forKey: .offBudget)) ?? 0
        planned = (try? container.decodeIfPresent(Double.self, forKey: .planned)) ?? 0
        savings = (try? container.decodeIfPresent(Double.self, forKey: .savings)) ?? 0
    }
}
