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
    
    /// Check if budget is exceeded: only a defined budget can be (none: no overspending)
    var isExceeded: Bool {
        budget > 0 && consummed > budget
    }
    
    /// Consumption (in %) beyond which a budget is near its limit.
    static let warningProgress: Double = 80

    /// Whether a defined budget is near its limit without being exceeded yet.
    var isWarning: Bool {
        budget > 0 && progress > Self.warningProgress && !isExceeded
    }
}
