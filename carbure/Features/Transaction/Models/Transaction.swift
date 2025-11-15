//
//  Transaction.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation
import UIKit

/**
 * The Transaction model - Pure data structure
 */
struct Transaction: Codable, Identifiable, Hashable {
    
    // MARK: - Properties
    
    let id: Int
    let date: String
    let rdate: String
    let type: Int
    let label: String
    var category: Int
    let amount: Double
    let card: String
    var pointed: Int
    
    // MARK: - Computed Properties
    
    /// Transaction type based on amount
    var transactionType: String {
        amount <= 0 ? "DEBIT" : "CREDIT"
    }
    
    /// Check if transaction is pointed
    var isPointed: Bool {
        pointed == 1
    }
    
    // MARK: - Mutating Methods
    
    /// Mark transaction as pointed
    mutating func setPointed() {
        pointed = 1
    }
    
    /// Update transaction category
    mutating func setCategory(categoryId: Int) {
        category = categoryId
    }
}
