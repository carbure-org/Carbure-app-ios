//
//  Category.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import Foundation
import SwiftUI

struct Category: Codable, Identifiable, Hashable{
    
    let id: Int
    let name: String
    let parent_category: Int
    let type: String
    let budget: Double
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
        
        switch categoryColor {
            case "red":
                return UIColor.red
            case "blue":
                return UIColor.blue
            case "green":
                return  UIColor(hue: 0.2778, saturation: 1, brightness: 0.73, alpha: 1.0)
            case "purple":
                return UIColor(hue: 0.8111, saturation: 1, brightness: 0.65, alpha: 1.0)
            case "yellow":
                return UIColor(hue: 0.1611, saturation: 1, brightness: 0.93, alpha: 1.0)
            case "brown":
                return UIColor.brown
            case "cyan":
                return UIColor(hue: 0.5194, saturation: 1, brightness: 0.6, alpha: 1.0)
            case "darkGray":
                return UIColor(hue: 0.5778, saturation: 1, brightness: 0.14, alpha: 1.0)
            case "gray":
                return UIColor.gray
            case "magenta" :
                return UIColor.magenta
            case "pink":
                return UIColor(hue: 0.85, saturation: 1, brightness: 0.83, alpha: 1.0)
            case "orange":
                return UIColor.orange
            case "mint":
                return UIColor.systemMint
            default:
                return UIColor.gray
        }
    }
}
