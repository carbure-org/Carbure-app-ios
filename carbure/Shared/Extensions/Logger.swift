//
//  Logger.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import Foundation

import OSLog

/**
 * The Logger class is used to log messages in the console.
 */
extension Logger {
    
    // Using your bundle identifier is a great way to ensure a unique identifier.
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.carbure.app"

    // Logs the view cycles like a view that appeared.
    static let viewCycle = Logger(subsystem: subsystem, category: "viewcycle")

    // All logs related to tracking and analytics.
    static let statistics = Logger(subsystem: subsystem, category: "statistics")
}
