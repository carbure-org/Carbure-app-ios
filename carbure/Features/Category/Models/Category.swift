//
//  Category.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation
import SwiftUI

/**
 * The Category model - Pure data structure
 */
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
    
    /// Return the icon, with fallback to default
    var displayIcon: String {
        icon.isEmpty ? "star" : icon
    }
}
