//
//  UIColor.swift
//  carbure
//
//  Created by Ludovic Toinel on 02/01/2024.
//

import SwiftUI

extension UIColor {
    
    /**
     * Return the UIColor from the Color String value
     */
   static func getCustomColor(color: String) -> UIColor{
        
        switch color {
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
