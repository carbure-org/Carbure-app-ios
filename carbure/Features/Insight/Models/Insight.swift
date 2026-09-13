//
//  Insight.swift
//  carbure
//
//  Created by Ludovic Toinel on 02/12/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation

/**
 * The Insight model - Pure data structure
 */
struct Insight: Codable, Identifiable, Hashable {

    // MARK: - Aggregate Rows

    /// Names of the aggregate rows the API returns alongside the per-category rows.
    enum AggregateName {
        static let credit = "CREDIT"
        static let plannedBudget = "BUDGET-PLANIFIE"
        static let debit = "DEBIT"
    }

    // MARK: - Properties
    
    let id: Int
    let name: String
    let amount: Double
    let color: String
    
    // MARK: - Computed Properties
    
    /// Check if amount is positive (income)
    var isPositive: Bool {
        amount > 0
    }
    
    /// Check if amount is negative (expense)
    var isNegative: Bool {
        amount < 0
    }
    
    /// Absolute value of amount
    var absoluteAmount: Double {
        abs(amount)
    }
}

// MARK: - Aggregate Lookup

extension Collection where Element == Insight {

    /// Absolute amount of the aggregate row with the given name, or zero when absent.
    func amount(ofAggregate name: String) -> Double {
        first { $0.name == name }?.absoluteAmount ?? 0
    }
}

