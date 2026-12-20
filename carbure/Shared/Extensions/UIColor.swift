//
//  UIColor.swift
//  carbure
//
//  Created by Ludovic Toinel on 02/01/2024.
//

import SwiftUI

extension UIColor {
    
    /// Contrast of the named colors on a dark background.
    private enum DarkMode {
        /// Colors darker than this luminance are lightened, the darkest the most.
        static let targetLuminance: CGFloat = 0.5
        static let maximumBlend: CGFloat = 0.45
    }

    /**
     * Return the UIColor from the Color String value, lightened in dark mode so that it
     * stays readable on a dark background.
     */
    static func getCustomColor(color: String) -> UIColor {
        let base = baseColor(color)
        return UIColor { traits in
            traits.userInterfaceStyle == .dark ? base.lightenedForDarkMode() : base
        }
    }

    // MARK: - Status colors of the texts

    /// Green, orange and red for small texts: the system colors on a dark background, darker
    /// shades on a light one (contrast of at least 4.5).
    static let readableGreen = readable(.systemGreen, light: UIColor(red: 0.12, green: 0.48, blue: 0.21, alpha: 1))
    static let readableOrange = readable(.systemOrange, light: UIColor(red: 0.70, green: 0.28, blue: 0, alpha: 1))
    static let readableRed = readable(.systemRed, light: UIColor(red: 0.84, green: 0, blue: 0.08, alpha: 1))

    private static func readable(_ color: UIColor, light: UIColor) -> UIColor {
        UIColor { $0.userInterfaceStyle == .dark ? color : light }
    }

    /// `self` blended with white in proportion to how dark it is.
    func lightenedForDarkMode() -> UIColor {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        guard getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return self }
        let luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue
        let blend = min(max(DarkMode.targetLuminance - luminance, 0), DarkMode.maximumBlend)
        return UIColor(
            red: red + (1 - red) * blend,
            green: green + (1 - green) * blend,
            blue: blue + (1 - blue) * blend,
            alpha: alpha
        )
    }

    private static func baseColor(_ color: String) -> UIColor {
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
            case "teal":
                return UIColor.systemTeal
            case "indigo":
                return UIColor.systemIndigo
            case "amber":
                return UIColor(red: 1, green: 0.76, blue: 0.03, alpha: 1)
            case "lime":
                return UIColor(red: 0.55, green: 0.76, blue: 0.29, alpha: 1)
            case "lightGray":
                return UIColor.lightGray
            default:
                return UIColor.gray
        }
    }
}
