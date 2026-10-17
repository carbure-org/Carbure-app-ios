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
    /// Material Icons name chosen by the administrator (`nil`: none).
    var icon: String?

    /// SF Symbol of the icon.
    var displayIcon: String {
        CategoryIcon.symbolName(for: icon)
    }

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

// MARK: - Decoding

extension Insight {

    /// Tolerant decoding: the name is free text and the amount of a failed query is 0.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        name = container.decodeLenientString(forKey: .name)
        amount = (try? container.decodeIfPresent(Double.self, forKey: .amount)) ?? 0
        color = container.decodeLenientString(forKey: .color, default: "gray")
        icon = try? container.decodeIfPresent(String.self, forKey: .icon)
    }
}

