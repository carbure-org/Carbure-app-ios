//
//  Category.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation
import SwiftUI

/// Data model representing a category of transactions (can be hierarchical).
struct Category: Codable, Identifiable, Hashable {
    
    // MARK: - Properties
    
    let id: Int
    let name: String
    let parent_category: Int
    let type: String
    let icon: String
    let color: String
    
    // MARK: - Computed Properties
    
    /// Return true if the category is a root category
    var isRoot: Bool {
        parent_category == 0
    }
    
    /// SF Symbol of the icon (Material Icons names of the server mapped), with fallback to default
    var displayIcon: String {
        CategoryIcon.symbolName(for: icon)
    }
}

// MARK: - Decoding

extension Category {

    /// Tolerant decoding: `parent_category` is nullable in the database, and the server
    /// turns the numeric-looking texts into JSON numbers.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        name = container.decodeLenientString(forKey: .name)
        parent_category = (try? container.decodeIfPresent(Int.self, forKey: .parent_category)) ?? 0
        type = container.decodeLenientString(forKey: .type, default: "DEBIT")
        icon = container.decodeLenientString(forKey: .icon)
        color = container.decodeLenientString(forKey: .color, default: "gray")
    }
}
