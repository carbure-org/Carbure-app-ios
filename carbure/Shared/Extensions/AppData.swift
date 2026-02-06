//
//  App.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import Foundation

enum AppData {
    
    /// Default fallback icon name when bundle icon is not found.
    private static let fallbackIcon = "AppIcon"
    /// Default fallback version string.
    private static let fallbackVersion = "1.0.0"
    /// Default fallback build string.
    private static let fallbackBuild = "1"

    /// Return the app icon name from the bundle.
    ///
    /// - Parameter bundle: The bundle to search for the icon. Defaults to main bundle.
    /// - Returns: The icon file name or a fallback if not found.
    static func icon(in bundle: Bundle = .main) -> String {
        guard let icons = bundle.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any],
              let primaryIcon = icons["CFBundlePrimaryIcon"] as? [String: Any],
              let iconFiles = primaryIcon["CFBundleIconFiles"] as? [String],
              let iconFileName = iconFiles.last else {
            return fallbackIcon
        }
        return iconFileName
    }

    /// Return the app version from the bundle.
    ///
    /// - Parameter bundle: The bundle to read the version from. Defaults to main bundle.
    /// - Returns: The version string or a fallback if not found.
    static func version(in bundle: Bundle = .main) -> String {
        guard let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
            return fallbackVersion
        }
        return version
    }

    /// Return the build version from the bundle.
    ///
    /// - Parameter bundle: The bundle to read the build version from. Defaults to main bundle.
    /// - Returns: The build version string or a fallback if not found.
    static func buildVersion(in bundle: Bundle = .main) -> String {
        guard let version = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String else {
            return fallbackBuild
        }
        return version
    }
}
