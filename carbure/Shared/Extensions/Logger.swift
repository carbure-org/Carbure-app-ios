//
//  Logger.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import OSLog

/// Log categories of the app, to filter its messages in Console.
extension Logger {

    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.carbure.app"

    /// Requests to the Carbure API and the session.
    static let network = Logger(subsystem: subsystem, category: "network")

    /// Loading and caching of the household data (`CarbureDataManager`).
    static let data = Logger(subsystem: subsystem, category: "data")

    /// App lifecycle, notifications, settings, login and bank sync.
    static let app = Logger(subsystem: subsystem, category: "app")
}
