//
//  App.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import Foundation

enum AppData {
    
    /**
     * Return the app icon.
     */
    static func icon(in bundle: Bundle = .main) -> String {
        
        guard let icons = bundle.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any],
              
                let primaryIcon = icons["CFBundlePrimaryIcon"] as? [String: Any],
              let iconFiles = primaryIcon["CFBundleIconFiles"] as? [String],
              
                let iconFileName = iconFiles.last else {
            
            fatalError("Could not find icons in bundle")
        }
        
        return iconFileName
    }
    
    /**
     * Return the app version
     */
    static func version(in bundle: Bundle = .main) -> String {
        guard let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
            fatalError("CFBundleShortVersionString should not be missing from info dictionary")
        }
        return version
    }
    
    /**
     * Return the build version
     */
    static func buildVersion(in bundle: Bundle = .main) -> String {
        guard let version = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String else {
            fatalError("CFBundleVersion should not be missing from info dictionary")
        }
        return version
    }
    
    
    
    
}
