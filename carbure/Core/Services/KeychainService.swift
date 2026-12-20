//
//  KeychainService.swift
//  carbure
//
//  Created by Ludovic Toinel on February 2026.
//

import Foundation
import Security

/// Service for securely storing and retrieving credentials from the Keychain.
final class KeychainService: @unchecked Sendable {

    // MARK: - Singleton

    static let shared = KeychainService()

    // MARK: - Constants

    private enum Keys {
        static let service = "com.carbure.app"
        static let usernameAccount = "carbure_username"
        static let passwordAccount = "carbure_password"
        static let serverAccount = "carbure_server"
        static let deviceTokenAccount = "carbure_device_token"
    }

    // MARK: - Properties

    /// Keychain service of the items: the app's own, or one of a test.
    private let service: String

    // MARK: - Initialization

    /// - Parameter service: Keychain service of the items; tests use their own so that
    ///   they never touch the credentials of the app.
    init(service: String = Keys.service) {
        self.service = service
    }

    // MARK: - Public Methods

    /// Save credentials to Keychain, bound to the server they were typed for.
    ///
    /// - Parameters:
    ///   - username: The user's username.
    ///   - password: The user's password.
    ///   - server: The server URL the credentials belong to.
    /// - Returns: True if saved successfully.
    @discardableResult
    func saveCredentials(username: String, password: String, server: String) -> Bool {
        let usernameSaved = save(key: Keys.usernameAccount, value: username)
        let passwordSaved = save(key: Keys.passwordAccount, value: password)
        let serverSaved = save(key: Keys.serverAccount, value: server)
        return usernameSaved && passwordSaved && serverSaved
    }

    /// Retrieve stored credentials from Keychain.
    ///
    /// Credentials saved without their server, by older versions, are not returned: the
    /// password must never be sent to a server it was not typed for.
    /// - Returns: The username, password and server, or nil if not found.
    func getCredentials() -> (username: String, password: String, server: String)? {
        guard let username = retrieve(key: Keys.usernameAccount),
              let password = retrieve(key: Keys.passwordAccount),
              let server = retrieve(key: Keys.serverAccount) else {
            return nil
        }
        return (username, password, server)
    }

    /// Delete stored credentials from Keychain.
    func deleteCredentials() {
        delete(key: Keys.usernameAccount)
        delete(key: Keys.passwordAccount)
        delete(key: Keys.serverAccount)
    }

    /// The push token of this device, kept between launches.
    var deviceToken: String? {
        get { retrieve(key: Keys.deviceTokenAccount) }
        set {
            if let newValue {
                save(key: Keys.deviceTokenAccount, value: newValue)
            } else {
                delete(key: Keys.deviceTokenAccount)
            }
        }
    }

    /// Check if credentials are stored in Keychain.
    var hasStoredCredentials: Bool {
        getCredentials() != nil
    }

    // MARK: - Private Methods

    @discardableResult
    private func save(key: String, value: String) -> Bool {
        guard let data = value.data(using: .utf8) else { return false }

        // Delete existing item first
        delete(key: key)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }

    private func retrieve(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }

        return value
    }

    private func delete(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]

        SecItemDelete(query as CFDictionary)
    }
}
