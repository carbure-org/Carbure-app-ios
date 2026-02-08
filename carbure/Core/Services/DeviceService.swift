//
//  DeviceService.swift
//  carbure
//
//  Created by Claude Code on February 2026.
//

import Foundation
import UIKit
import OSLog

/// Service for managing device information and push notification tokens.
@MainActor
final class DeviceService {

    // MARK: - Singleton

    static let shared = DeviceService()

    // MARK: - Constants

    private enum Keys {
        static let deviceToken = "devicePushToken"
    }

    // MARK: - Properties

    /// The device token for push notifications.
    /// Persisted in UserDefaults to be available immediately on app launch.
    private(set) var deviceToken: String? {
        didSet {
            if let token = deviceToken {
                UserDefaults.standard.set(token, forKey: Keys.deviceToken)
                Logger.viewCycle.info("Device token persisted to UserDefaults")
            }
        }
    }

    /// The device model name (e.g., "iPhone 15 Pro").
    var deviceName: String {
        UIDevice.current.model
    }

    /// The device model identifier (e.g., "iPhone16,1").
    var deviceModelIdentifier: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let machineMirror = Mirror(reflecting: systemInfo.machine)
        let identifier = machineMirror.children.reduce("") { identifier, element in
            guard let value = element.value as? Int8, value != 0 else { return identifier }
            return identifier + String(UnicodeScalar(UInt8(value)))
        }
        return identifier
    }

   
    /// Device information dictionary for API calls.
    var deviceInfo: [String: String] {
        [
            "name": deviceModelIdentifier,
            "deviceToken": deviceToken ?? ""
        ]
    }

    // MARK: - Initialization

    private init() {
        // Load persisted device token from UserDefaults
        if let persistedToken = UserDefaults.standard.string(forKey: Keys.deviceToken) {
            deviceToken = persistedToken
            Logger.viewCycle.info("Device token loaded from UserDefaults: \(persistedToken.prefix(20))...")
        }
    }

    // MARK: - Methods

    /// Update the device token from APNs data.
    func updateDeviceToken(from tokenData: Data) {
        let token = tokenData.map { String(format: "%02.2hhx", $0) }.joined()
        deviceToken = token
        Logger.viewCycle.info("Device token updated: \(token.prefix(20))...")
    }
}
