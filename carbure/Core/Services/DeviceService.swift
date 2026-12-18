//
//  DeviceService.swift
//  carbure
//
//  Created by Claude Code on February 2026.
//

import Foundation
import OSLog

/// Service for managing device information and push notification tokens.
@MainActor
final class DeviceService {

    // MARK: - Singleton

    static let shared = DeviceService()

    // MARK: - Constants

    private enum Keys {
        /// Former `UserDefaults` key of the token, now kept in the Keychain.
        static let legacyDeviceToken = "devicePushToken"
    }

    // MARK: - Properties

    /// The device token for push notifications.
    /// Persisted in the Keychain to be available immediately on app launch.
    private(set) var deviceToken: String? {
        didSet {
            KeychainService.shared.deviceToken = deviceToken
        }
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

    // MARK: - Initialization

    private init() {
        if let legacyToken = UserDefaults.standard.string(forKey: Keys.legacyDeviceToken) {
            // `didSet` does not run in an initializer: the token is moved explicitly
            KeychainService.shared.deviceToken = legacyToken
            UserDefaults.standard.removeObject(forKey: Keys.legacyDeviceToken)
            deviceToken = legacyToken
        } else {
            deviceToken = KeychainService.shared.deviceToken
        }
    }

    // MARK: - Methods

    /// Update the device token from APNs data.
    func updateDeviceToken(from tokenData: Data) {
        let token = tokenData.map { String(format: "%02.2hhx", $0) }.joined()
        deviceToken = token
        Logger.app.info("Device token updated")
    }
}
