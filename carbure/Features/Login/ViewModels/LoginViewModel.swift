//
//  LoginViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 09/12/2023.
//

import Foundation
import SwiftUI
import OSLog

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
    @Published var serverURL: String = "" {
        didSet { if serverURL != oldValue { serverCheck = .idle } }
    }
    /// Result of the last test of the server URL, reset when the URL changes.
    @Published private(set) var serverCheck: ServerCheck = .idle
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isAuthenticated = false
    /// Second step of a two-factor login, while the code is asked.
    @Published private(set) var mfaChallenge: MfaChallenge?
    /// Code typed for the second step: 6 digits, or a recovery code.
    @Published var mfaCode: String = ""
    /// Recovery codes given once when the authenticator was registered at login.
    @Published private(set) var recoveryCodes: [String] = []
    /// Server link opened from a QR code, waiting for the user to confirm it.
    @Published private(set) var pendingServerLink: ServerLink?

    /// Whether biometric authentication is enabled by the user.
    @AppStorage(Keys.biometricEnabled) var isBiometricEnabled = false

    // MARK: - Properties

    private let networkService: CarbureNetworkService
    private let keychainService: KeychainService
    private let biometricService: any BiometricAuthenticating
    /// Store holding the server URL and the last username.
    /// Injectable so tests run against their own suite instead of whatever the app
    /// happens to have persisted on the device.
    private let defaults: UserDefaults

    // MARK: - Constants

    private enum Keys {
        static let savedUsername = "savedUsername"
        static let biometricEnabled = "biometricAuthEnabled"
    }

    private enum Mfa {
        /// Shortest code accepted: the 6 digits of an authenticator app.
        static let minimumCodeLength = 6
    }

    /// Credentials of a login waiting for its second factor, saved once it succeeds.
    private var pendingCredentials: (username: String, password: String, remember: Bool)?
    /// Set by a logout: the login screen then waits for the user instead of asking for
    /// Face ID at once, which would sign them back in.
    private var hasSignedOut = false

    // MARK: - Computed Properties

    /// Check if the form is valid for submission.
    var isFormValid: Bool {
        !username.trimmingCharacters(in: .whitespaces).isEmpty &&
        !password.isEmpty &&
        isValidURL(serverURL)
    }

    /// Whether the server URL of the form can be used.
    var isServerURLValid: Bool {
        isValidURL(serverURL)
    }

    /// Check if there is an error to display.
    var hasError: Bool {
        errorMessage != nil
    }

    /// Whether the code of the second factor can be sent.
    var isMfaCodeValid: Bool {
        mfaCode.trimmingCharacters(in: .whitespaces).count >= Mfa.minimumCodeLength
    }

    /// Whether the recovery codes are waiting for the user to keep them.
    var hasRecoveryCodes: Bool {
        !recoveryCodes.isEmpty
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

    /// Whether the login screen asks for the biometric login as it appears: at launch,
    /// not after a logout, and not before a server link opened with the app is confirmed.
    var shouldStartBiometricLogin: Bool {
        canUseBiometricLogin && !hasSignedOut && pendingServerLink == nil
    }

    // MARK: - Initialization

    /// - Parameters:
    ///   - defaults: Store of the server URL and the last username.
    ///   - networkService: The shared service in the app, one answered by a stubbed
    ///     server in the tests.
    ///   - keychainService: Store of the credentials of the biometric login.
    ///   - biometricService: Face ID or Touch ID of the device.
    init(
        defaults: UserDefaults = .standard,
        networkService: CarbureNetworkService = .shared,
        keychainService: KeychainService = .shared,
        biometricService: any BiometricAuthenticating = BiometricAuthService.shared
    ) {
        self.defaults = defaults
        self.networkService = networkService
        self.keychainService = keychainService
        self.biometricService = biometricService
        _isBiometricEnabled = AppStorage(wrappedValue: false, Keys.biometricEnabled, store: defaults)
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

        let trimmedUsername = username.trimmingCharacters(in: .whitespaces)
        do {
            try await checkServerVersion()
            let result = try await networkService.login(username: trimmedUsername, password: password)
            handle(result, username: trimmedUsername, password: password, remember: true)
        } catch {
            handleLoginError(error)
        }

        isLoading = false
    }

    /// Send the code of the second factor of the login in progress.
    func submitMfaCode() async {
        guard let challenge = mfaChallenge, isMfaCodeValid else { return }

        isLoading = true
        errorMessage = nil

        do {
            let codes = try await networkService.verifyMfa(challenge: challenge, code: mfaCode.trimmingCharacters(in: .whitespaces))
            mfaChallenge = nil
            mfaCode = ""
            if codes.isEmpty {
                completeLogin()
            } else {
                // The session opens once the user has kept his recovery codes
                recoveryCodes = codes
            }
        } catch {
            handleMfaError(error)
        }

        isLoading = false
    }

    /// Give up the second factor and go back to the login form, without its error.
    func cancelMfa() {
        endMfa()
        errorMessage = nil
    }

    /// The user has kept his recovery codes: open the session.
    func acknowledgeRecoveryCodes() {
        recoveryCodes = []
        completeLogin()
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
            // The password is only sent to the server it was typed for, whatever the form shows
            guard ServerLink.normalized(serverURL) == credentials.server else {
                errorMessage = NSLocalizedString("The saved credentials belong to another server. Please login with password.", comment: "Biometric credentials of another server error")
                isLoading = false
                return
            }
            saveServerURL()

            // Login with stored credentials
            try await checkServerVersion()
            let result = try await networkService.login(
                username: credentials.username,
                password: credentials.password
            )
            username = credentials.username
            handle(result, username: credentials.username, password: credentials.password, remember: false)
        } catch let biometricError as BiometricAuthService.BiometricError {
            if case .userCancelled = biometricError {
                // User cancelled, don't show error
            } else {
                errorMessage = biometricError.localizedDescription
            }
        } catch {
            handleLoginError(error, usedStoredCredentials: true)
        }

        isLoading = false
    }

    /// Open the demo mode: the app signs in to the public demo server, whose sample data is
    /// shared by every visitor. The configured server and the saved credentials are untouched.
    func startDemo() async {
        isLoading = true
        errorMessage = nil
        password = ""
        do {
            try await networkService.startDemoSession()
            isAuthenticated = true
        } catch {
            Logger.app.error("Demo session failed: \(error.localizedDescription)")
            errorMessage = NSLocalizedString("The demo server is not available. Please try again later", comment: "Demo server error")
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

    /// Check that the typed server URL answers `GET /health`, without saving it.
    func testServer() async {
        let testedURL = serverURL
        guard isValidURL(testedURL) else { return }
        serverCheck = .checking
        let result: ServerCheck
        do {
            let health = try await networkService.fetchHealth(of: testedURL)
            result = Self.compatibility(of: health).map(ServerCheck.init) ?? .reachable(version: health.version ?? "")
        } catch {
            Logger.app.error("Server test failed: \(error.localizedDescription)")
            result = .unreachable
        }
        // The URL may have been edited while the server was answering
        if serverURL == testedURL { serverCheck = result }
    }

    /// Check, when the login screen opens, that the saved server works with this app, so
    /// that an old server is explained before anything is typed.
    /// - Returns: `false` when the server is not compatible: the error is shown, and the
    ///   automatic Face ID login must not start. An unreachable server is left to the login.
    func checkServerCompatibility() async -> Bool {
        let checkedURL = serverURL
        guard isValidURL(checkedURL), let health = try? await networkService.fetchHealth(of: checkedURL) else { return true }
        guard let error = Self.compatibility(of: health) else { return true }
        Logger.app.notice("Incompatible server \(health.version ?? "?"): \(String(describing: error))")
        if serverURL == checkedURL {
            serverCheck = ServerCheck(error)
            errorMessage = error.errorDescription
        }
        return false
    }

    /// Clear any displayed error.
    func clearError() {
        errorMessage = nil
    }

    /// Read a link opening the app. A link to another server or account is kept until the
    /// user confirms it, as it could point to a server pretending to be the user's.
    /// - Returns: whether `url` was a server link.
    @discardableResult
    func open(_ url: URL) -> Bool {
        guard let link = ServerLink(url: url) else { return false }
        pendingServerLink = link
        if !requiresNewSession(for: link) { applyServerLink() }
        return true
    }

    /// Use the server of the confirmed link: the current session ends when it was on another
    /// server or account, and the login form is filled with the link.
    func applyServerLink() {
        guard let link = pendingServerLink else { return }
        pendingServerLink = nil
        let serverChanged = ServerLink.normalized(serverURL) != link.serverURL
        if isAuthenticated && requiresNewSession(for: link) { logout() }
        // The saved password belongs to the previous server: never send it to this one
        if serverChanged { keychainService.deleteCredentials() }
        serverURL = link.serverURL
        saveServerURL()
        if let linkUsername = link.username { username = linkUsername }
        if !isAuthenticated { password = "" }
        errorMessage = nil
    }

    /// Use `newURL` as the server, from the settings: on another server, the session ends and
    /// the saved password is forgotten, as it must never be sent to that server.
    func changeServer(to newURL: String) {
        guard isValidURL(newURL) else { return }
        if ServerLink.normalized(newURL) != ServerConfiguration.baseURL {
            if isAuthenticated { logout() }
            keychainService.deleteCredentials()
        }
        serverURL = newURL
        saveServerURL()
    }

    /// Ignore the server link: the app stays on its current server.
    func dismissServerLink() {
        pendingServerLink = nil
    }

    /// End the session. The saved credentials are kept for the next biometric login.
    func logout() {
        networkService.logout()
        isAuthenticated = false
        hasSignedOut = true
        password = ""
    }

    // MARK: - Private Methods

    /// Forget the login waiting for its second factor.
    private func endMfa() {
        mfaChallenge = nil
        mfaCode = ""
        pendingCredentials = nil
        networkService.logout()
    }

    /// Open the session, or ask the code of the second factor.
    private func handle(_ result: LoginResult, username: String, password: String, remember: Bool) {
        pendingCredentials = (username, password, remember)
        switch result {
        case .session:
            completeLogin()
        case .challenge(let challenge):
            mfaCode = ""
            mfaChallenge = challenge
        }
    }

    /// Save what the login needs to remember, then show the app.
    private func completeLogin() {
        if let credentials = pendingCredentials, credentials.remember {
            saveUsername()
            // If biometric is enabled, save credentials to Keychain
            if isBiometricEnabled {
                keychainService.saveCredentials(
                    username: credentials.username,
                    password: credentials.password,
                    server: ServerLink.normalized(serverURL)
                )
            }
        }
        pendingCredentials = nil
        isAuthenticated = true
        // Clear sensitive data from memory
        password = ""
    }

    /// Refuse to log in to a server too old for the app, or needing a newer app
    /// (`version` and `min_mobile_version` of `GET /health`). A server that does not answer
    /// the health check is left to the login request.
    private func checkServerVersion() async throws {
        guard let health = try? await networkService.fetchHealth() else { return }
        if let error = Self.compatibility(of: health) { throw error }
    }

    /// Why the app cannot work with the server of `health`, `nil` when it can.
    private static func compatibility(of health: ServerHealth) -> LoginError? {
        if health.isTooOld { return .serverTooOld }
        if health.requiresUpdate(of: AppData.version()) { return .updateRequired }
        return nil
    }

    private func handleMfaError(_ error: Error) {
        guard let serverError = error as? ServerError else {
            handleLoginError(error)
            return
        }
        switch serverError.statusCode {
        case ServerError.Status.unauthorized:
            errorMessage = NSLocalizedString("Invalid code. Please try again", comment: "Two-factor code error")
            mfaCode = ""
        case ServerError.Status.forbidden:
            errorMessage = NSLocalizedString("The login has expired. Please sign in again", comment: "Two-factor challenge expired")
            endMfa()
        default:
            handleLoginError(error)
            if serverError.statusCode == ServerError.Status.locked { endMfa() }
        }
    }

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

    private func requiresNewSession(for link: ServerLink) -> Bool {
        let otherUser = link.username.map { $0 != username.trimmingCharacters(in: .whitespaces) } ?? false
        let inDemo = isAuthenticated && networkService.isDemoMode
        return inDemo || ServerLink.normalized(serverURL) != link.serverURL || otherUser
    }

    private func isValidURL(_ urlString: String) -> Bool {
        ServerConfiguration.isValidServerURL(urlString)
    }

    /// Show why the login failed.
    /// - Parameter usedStoredCredentials: The login used the credentials saved for the
    ///   biometric login: refused, they are outdated and forgotten. A password typed
    ///   wrong in the form leaves them untouched.
    private func handleLoginError(_ error: Error, usedStoredCredentials: Bool = false) {
        switch error {
        case let loginError as LoginError:
            errorMessage = loginError.errorDescription
        case let serverError as ServerError:
            if serverError.statusCode == ServerError.Status.unauthorized && usedStoredCredentials {
                keychainService.deleteCredentials()
            }
            errorMessage = Self.message(for: serverError)
        default:
            // No answer of the server: unreachable, or an answer the app cannot read
            if error is URLError {
                errorMessage = NSLocalizedString("Unable to connect to server. Please check the URL and your connection", comment: "Connection failed error")
            } else {
                errorMessage = error.localizedDescription
            }
        }
    }

    private static func message(for error: ServerError) -> String {
        switch error.statusCode {
        case ServerError.Status.unauthorized:
            return NSLocalizedString("Invalid username or password", comment: "Authentication error")
        case ServerError.Status.locked:
            return NSLocalizedString("Account locked after too many failed attempts. Ask an administrator to unlock it", comment: "Account locked error")
        case ServerError.Status.forbidden:
            return error.message ?? NSLocalizedString("Server error. Please try again later", comment: "Server error")
        case ServerError.Status.notFound:
            return NSLocalizedString("Server not found. Please check the URL", comment: "Server not found error")
        default:
            return NSLocalizedString("Server error. Please try again later", comment: "Server error")
        }
    }
}

// MARK: - Server Check

/// Result of the test of a server URL from the login screen.
enum ServerCheck: Equatable {
    case idle
    case checking
    case reachable(version: String)
    /// The server answers but needs a newer version of the app.
    case updateRequired
    /// The server answers but is older than the app supports.
    case serverTooOld
    case unreachable

    init(_ error: LoginError) {
        switch error {
        case .updateRequired: self = .updateRequired
        case .serverTooOld: self = .serverTooOld
        }
    }
}

// MARK: - Login Error

enum LoginError: LocalizedError {
    /// The server needs a newer version of the app.
    case updateRequired
    /// The server is older than `ServerHealth.minimumServerVersion`.
    case serverTooOld

    var errorDescription: String? {
        switch self {
        case .updateRequired:
            return NSLocalizedString("This server needs a newer version of Carbure. Please update the app", comment: "App update required error")
        case .serverTooOld:
            return String(format: NSLocalizedString("This Carbure server is too old for the app. Ask its administrator to update it to version %@ or later", comment: "Server too old error, with the lowest server version supported"), ServerHealth.minimumServerVersion)
        }
    }
}
