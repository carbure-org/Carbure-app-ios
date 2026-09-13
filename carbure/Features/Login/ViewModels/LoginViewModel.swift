//
//  LoginViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 09/12/2023.
//  Refactored: February 2026
//

import Foundation
import SwiftUI

/// ViewModel managing the login form state and authentication.
///
/// Responsibilities:
/// - Validate username/password fields.
/// - Call the authentication API and store the token in memory.
/// - Support biometric authentication with credentials stored in Keychain.
/// - Expose loading and error states for the view.
@MainActor
final class LoginViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published var username: String = ""
    @Published var password: String = ""
    @Published var serverURL: String = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isAuthenticated = false

    /// Whether biometric authentication is enabled by the user.
    @AppStorage("biometricAuthEnabled") var isBiometricEnabled = false

    // MARK: - Properties

    private let networkService = CarbureNetworkService.shared
    private let keychainService = KeychainService.shared
    private let biometricService = BiometricAuthService.shared
    /// Store holding the server URL and the last username.
    /// Injectable so tests run against their own suite instead of whatever the app
    /// happens to have persisted on the device.
    private let defaults: UserDefaults

    // MARK: - Constants

    private enum Keys {
        static let savedUsername = "savedUsername"
    }

    // MARK: - Computed Properties

    /// Check if the form is valid for submission.
    var isFormValid: Bool {
        !username.trimmingCharacters(in: .whitespaces).isEmpty &&
        !password.isEmpty &&
        isValidURL(serverURL)
    }

    /// Check if there is an error to display.
    var hasError: Bool {
        errorMessage != nil
    }

    /// Check if biometric authentication is available on this device.
    var isBiometricAvailable: Bool {
        biometricService.isBiometricAvailable
    }

    /// The type of biometric available (Face ID, Touch ID).
    var biometricType: BiometricAuthService.BiometricType {
        biometricService.biometricType
    }

    /// Check if biometric login can be performed.
    var canUseBiometricLogin: Bool {
        isBiometricEnabled && isBiometricAvailable && keychainService.hasStoredCredentials
    }

    // MARK: - Initialization

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        loadServerURL()
        loadUsername()
        isAuthenticated = networkService.isAuthenticated
    }

    // MARK: - Public Methods

    /// Attempt to login with current credentials.
    func login() async {
        guard isFormValid else {
            errorMessage = NSLocalizedString("Please fill in all fields correctly", comment: "Form validation error")
            return
        }

        isLoading = true
        errorMessage = nil

        // Save server URL to settings before login
        saveServerURL()

        do {
            _ = try await networkService.login(
                username: username.trimmingCharacters(in: .whitespaces),
                password: password
            )

            // Save username for next login
            saveUsername()

            // If biometric is enabled, save credentials to Keychain
            if isBiometricEnabled {
                keychainService.saveCredentials(
                    username: username.trimmingCharacters(in: .whitespaces),
                    password: password
                )
            }

            isAuthenticated = true
            // Clear sensitive data from memory
            password = ""
        } catch {
            handleLoginError(error)
        }

        isLoading = false
    }

    /// Attempt to login using biometric authentication.
    func loginWithBiometrics() async {
        guard canUseBiometricLogin else {
            errorMessage = NSLocalizedString("Biometric login is not available", comment: "Biometric unavailable error")
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            // Authenticate with biometrics
            let reason = NSLocalizedString("Authenticate to access Carbure", comment: "Biometric auth reason")
            let success = try await biometricService.authenticate(reason: reason)

            guard success else {
                isLoading = false
                return
            }

            // Get credentials from Keychain
            guard let credentials = keychainService.getCredentials() else {
                errorMessage = NSLocalizedString("No saved credentials found. Please login with password.", comment: "No credentials error")
                isLoading = false
                return
            }

            // Login with stored credentials
            _ = try await networkService.login(
                username: credentials.username,
                password: credentials.password
            )

            isAuthenticated = true
            username = credentials.username
        } catch let biometricError as BiometricAuthService.BiometricError {
            if case .userCancelled = biometricError {
                // User cancelled, don't show error
            } else {
                errorMessage = biometricError.localizedDescription
            }
        } catch {
            handleLoginError(error)
        }

        isLoading = false
    }

    /// Enable biometric authentication and save current credentials.
    func enableBiometricAuth() {
        guard isBiometricAvailable else {
            errorMessage = NSLocalizedString("Biometric authentication is not available on this device", comment: "Biometric not available")
            return
        }

        // Credentials will be saved on next successful login
        isBiometricEnabled = true
    }

    /// Disable biometric authentication and remove stored credentials.
    func disableBiometricAuth() {
        isBiometricEnabled = false
        keychainService.deleteCredentials()
    }

    /// Clear any displayed error.
    func clearError() {
        errorMessage = nil
    }

    /// Logout and clear session.
    func logout() {
        networkService.logout()
        isAuthenticated = false
        password = ""

        // Don't delete Keychain credentials - keep them for biometric login
    }

    // MARK: - Private Methods

    private func loadServerURL() {
        let storedURL = defaults.string(forKey: ServerConfiguration.userDefaultsKey)
        serverURL = storedURL ?? ServerConfiguration.defaultBaseURL
    }

    private func saveServerURL() {
        defaults.set(serverURL, forKey: ServerConfiguration.userDefaultsKey)
    }

    private func loadUsername() {
        username = defaults.string(forKey: Keys.savedUsername) ?? ""
    }

    private func saveUsername() {
        defaults.set(username.trimmingCharacters(in: .whitespaces), forKey: Keys.savedUsername)
    }

    private func isValidURL(_ urlString: String) -> Bool {
        guard !urlString.isEmpty,
              let url = URL(string: urlString),
              let scheme = url.scheme,
              (scheme == "http" || scheme == "https"),
              url.host != nil else {
            return false
        }
        return true
    }

    private func handleLoginError(_ error: Error) {
        if let afError = error.asAFError {
            switch afError {
            case .responseValidationFailed(let reason):
                switch reason {
                case .unacceptableStatusCode(let code):
                    if code == 401 {
                        errorMessage = NSLocalizedString("Invalid username or password", comment: "Authentication error")
                        // Clear stored credentials if they're invalid
                        if isBiometricEnabled {
                            keychainService.deleteCredentials()
                        }
                    } else if code == 404 {
                        errorMessage = NSLocalizedString("Server not found. Please check the URL", comment: "Server not found error")
                    } else {
                        errorMessage = NSLocalizedString("Server error. Please try again later", comment: "Server error")
                    }
                default:
                    errorMessage = NSLocalizedString("Connection error. Please try again", comment: "Connection error")
                }
            case .sessionTaskFailed:
                errorMessage = NSLocalizedString("Unable to connect to server. Please check the URL and your connection", comment: "Connection failed error")
            default:
                errorMessage = error.localizedDescription
            }
        } else {
            errorMessage = error.localizedDescription
        }
    }
}
