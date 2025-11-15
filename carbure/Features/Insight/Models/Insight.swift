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

