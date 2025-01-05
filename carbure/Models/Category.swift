//
//  Category.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import Foundation
import SwiftUI

/**
 * The Category model used to show the category in the app.
 */
struct Category: Codable, Identifiable, Hashable{
    
    let id: Int
    let name: String
    let parent_category: Int
    let type: String
    let icon: String
    let color: String
    
    /**
     * Return the default icon if set, the default one otherwise
     */
    func getIcon() -> String {
        if icon.isEmpty {
            return "star"
        }
        return icon
    }
    
    /**
     * Return true if the category is a root category
     */
    func isRoot() -> Bool {
        if (parent_category == 0){
            return true
        }
        return false
    }
    
    /**
     * We check if the category has childrens
     */
    func hasChildren(categories : [Category]) -> Bool {
        
        var hasChildren : Bool = false
        
        categories.forEach{
            if ($0.parent_category == id) {
                hasChildren = true
                return
            }
        }
        return hasChildren
    }
    
    /**
     * Return the UIColor from the Color String value
     */
    func getColor() -> UIColor {
        
        var categoryColor: String = color
        
        if !isRoot() {
            let parentCategory = CarbureServer.getCategory(categoryId: parent_category)
            categoryColor = parentCategory.color
        }

        return UIColor.getCustomColor(color:categoryColor);
    }
}
