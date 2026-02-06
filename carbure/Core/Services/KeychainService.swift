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
    }

    // MARK: - Initialization

    private init() {}

    // MARK: - Public Methods

    /// Save credentials to Keychain.
    ///
    /// - Parameters:
    ///   - username: The user's username.
    ///   - password: The user's password.
    /// - Returns: True if saved successfully.
    @discardableResult
    func saveCredentials(username: String, password: String) -> Bool {
        let usernameSaved = save(key: Keys.usernameAccount, value: username)
        let passwordSaved = save(key: Keys.passwordAccount, value: password)
        return usernameSaved && passwordSaved
    }

    /// Retrieve stored credentials from Keychain.
    ///
    /// - Returns: Tuple of (username, password) or nil if not found.
    func getCredentials() -> (username: String, password: String)? {
        guard let username = retrieve(key: Keys.usernameAccount),
              let password = retrieve(key: Keys.passwordAccount) else {
            return nil
        }
        return (username, password)
    }

    /// Delete stored credentials from Keychain.
    func deleteCredentials() {
        delete(key: Keys.usernameAccount)
        delete(key: Keys.passwordAccount)
    }

    /// Check if credentials are stored in Keychain.
    var hasStoredCredentials: Bool {
        getCredentials() != nil
    }

    // MARK: - Private Methods

    private func save(key: String, value: String) -> Bool {
        guard let data = value.data(using: .utf8) else { return false }

        // Delete existing item first
        delete(key: key)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Keys.service,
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
            kSecAttrService as String: Keys.service,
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
            kSecAttrService as String: Keys.service,
            kSecAttrAccount as String: key
        ]

        SecItemDelete(query as CFDictionary)
    }
}
