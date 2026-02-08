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

    /// A human-readable device name based on the model identifier.
    var deviceModelName: String {
        let identifier = deviceModelIdentifier

        // Map common identifiers to readable names
        let deviceNames: [String: String] = [
            // iPhone 16 series
            "iPhone17,1": "iPhone 16 Pro",
            "iPhone17,2": "iPhone 16 Pro Max",
            "iPhone17,3": "iPhone 16",
            "iPhone17,4": "iPhone 16 Plus",
            // iPhone 15 series
            "iPhone16,1": "iPhone 15 Pro",
            "iPhone16,2": "iPhone 15 Pro Max",
            "iPhone15,4": "iPhone 15",
            "iPhone15,5": "iPhone 15 Plus",
            // iPhone 14 series
            "iPhone15,2": "iPhone 14 Pro",
            "iPhone15,3": "iPhone 14 Pro Max",
            "iPhone14,7": "iPhone 14",
            "iPhone14,8": "iPhone 14 Plus",
            // iPhone 13 series
            "iPhone14,2": "iPhone 13 Pro",
            "iPhone14,3": "iPhone 13 Pro Max",
            "iPhone14,4": "iPhone 13 mini",
            "iPhone14,5": "iPhone 13",
            // iPhone 12 series
            "iPhone13,1": "iPhone 12 mini",
            "iPhone13,2": "iPhone 12",
            "iPhone13,3": "iPhone 12 Pro",
            "iPhone13,4": "iPhone 12 Pro Max",
            // iPhone 11 series
            "iPhone12,1": "iPhone 11",
            "iPhone12,3": "iPhone 11 Pro",
            "iPhone12,5": "iPhone 11 Pro Max",
            // iPhone SE
            "iPhone14,6": "iPhone SE (3rd generation)",
            "iPhone12,8": "iPhone SE (2nd generation)",
            // Simulator
            "i386": "Simulator",
            "x86_64": "Simulator",
            "arm64": "Simulator"
        ]

        return deviceNames[identifier] ?? identifier
    }

    /// Device information dictionary for API calls.
    var deviceInfo: [String: String] {
        [
            "name": deviceModelName,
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
