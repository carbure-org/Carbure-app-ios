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

// MARK: - Decoding

extension Transaction {

    /// Tolerant decoding: `card` is null for the transactions without a card, and the
    /// server turns the numeric-looking texts (a label, a card number) into JSON numbers.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        date = container.decodeLenientString(forKey: .date)
        rdate = container.decodeLenientString(forKey: .rdate)
        type = (try? container.decodeIfPresent(Int.self, forKey: .type)) ?? 0
        label = container.decodeLenientString(forKey: .label)
        category = (try? container.decodeIfPresent(Int.self, forKey: .category)) ?? 0
        amount = try container.decode(Double.self, forKey: .amount)
        card = container.decodeLenientString(forKey: .card)
        pointed = (try? container.decodeIfPresent(Int.self, forKey: .pointed)) ?? 0
    }
}
