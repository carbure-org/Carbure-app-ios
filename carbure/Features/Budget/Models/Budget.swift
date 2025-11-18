//
//  Budget.swift
//  carbure
//
//  Created by Ludovic Toinel on 30/10/2023.
//  Refactored to MVVM: November 15, 2025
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
    
    // MARK: - Computed Properties
    
    /// Remaining budget amount
    var remaining: Double {
        budget - consummed
    }
    
    /// Check if budget is exceeded
    var isExceeded: Bool {
        consummed > budget
    }
    
    /// Check if budget is warning (>80%)
    var isWarning: Bool {
        progress > 0.8 && !isExceeded
    }
}
