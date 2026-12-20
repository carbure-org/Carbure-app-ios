//
//  LoginViewModelTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import XCTest
@testable import carbure

@MainActor
final class LoginViewModelTests: XCTestCase {
    
    // MARK: - Properties
    
    var sut: LoginViewModel!

    /// Dedicated store, wiped around every test: asserting on the app's own defaults
    /// made this depend on whatever had been persisted on the device before.
    private var defaults: UserDefaults!
    /// Keychain of the tests, never the credentials of the app.
    private var keychain: KeychainService!
    private var biometrics: FakeBiometrics!

    private enum Fixtures {
        static let suiteName = "com.carbure.tests.login"
        static let defaultServerURL = "http://192.168.2.2:3002/api/"
        static let stagingServerURL = "https://staging.example.com/api/"
        static let productionServerURL = "https://api.example.com/"
        static let serverURLKey = "serverURL"
        static let usernameKey = "savedUsername"
        static let keychainService = "com.carbure.tests.login"
        static let username = "alice"
        static let password = "secret"
        static let mfaCode = "123456"
        static let expired = #"{"error":"Challenge expired","code":403}"#
        static let locked = #"{"error":"Too many attempts","code":423}"#
    }

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()
        UserDefaults.standard.removePersistentDomain(forName: Fixtures.suiteName)
        defaults = UserDefaults(suiteName: Fixtures.suiteName)
        keychain = KeychainService(service: Fixtures.keychainService)
        keychain.deleteCredentials()
        biometrics = FakeBiometrics()
        sut = LoginViewModel(defaults: defaults, keychainService: keychain, biometricService: biometrics)
    }

    override func tearDown() async throws {
        sut = nil
        keychain.deleteCredentials()
        keychain = nil
        biometrics = nil
        defaults = nil
        UserDefaults.standard.removePersistentDomain(forName: Fixtures.suiteName)
        try await super.tearDown()
    }

    // MARK: - Initialization Tests

    func testInit_SetsDefaultValues() {
        XCTAssertEqual(sut.username, "")
        XCTAssertEqual(sut.password, "")
        XCTAssertEqual(sut.serverURL, Fixtures.defaultServerURL)
        XCTAssertFalse(sut.isAuthenticated)
    }

    // MARK: - Login Tests

    func testLogin_WithAnIncompleteFormIsNotSent() async {
        let server = StubServer()
        sut = LoginViewModel(defaults: defaults, networkService: CarbureNetworkService(session: server.session))

        await sut.login()

        XCTAssertTrue(sut.hasError)
        XCTAssertTrue(server.requests().isEmpty)
    }

    func testLogin_ToAnUnreachableServerSaysSo() async {
        let server = StubServer()
        server.goOffline()
        sut = LoginViewModel(defaults: defaults, networkService: CarbureNetworkService(session: server.session))
        sut.username = "alice"
        sut.password = "secret"

        await sut.login()

        XCTAssertFalse(sut.isAuthenticated)
        XCTAssertEqual(sut.errorMessage, NSLocalizedString("Unable to connect to server. Please check the URL and your connection", comment: ""))
    }

    func testLogin_OpensTheSession() async {
        let server = StubServer()
        server.on("GET", ApiFixtures.Path.health, json: ApiFixtures.health)
        server.on("POST", ApiFixtures.Path.login, json: ApiFixtures.session)
        sut = LoginViewModel(defaults: defaults, networkService: CarbureNetworkService(session: server.session))
        sut.username = "alice"
        sut.password = "secret"

        await sut.login()

        XCTAssertTrue(sut.isAuthenticated)
        XCTAssertFalse(sut.hasError)
        XCTAssertEqual(sut.password, "", "The password is not kept in memory")
    }

    func testLogin_WrongPasswordIsReported() async {
        let server = StubServer()
        server.on("GET", ApiFixtures.Path.health, json: ApiFixtures.health)
        server.on("POST", ApiFixtures.Path.login, status: 401, json: ApiFixtures.unauthorized)
        sut = LoginViewModel(defaults: defaults, networkService: CarbureNetworkService(session: server.session))
        sut.username = "alice"
        sut.password = "wrong"

        await sut.login()

        XCTAssertFalse(sut.isAuthenticated)
        XCTAssertEqual(sut.errorMessage, NSLocalizedString("Invalid username or password", comment: ""))
    }

    func testLogin_ToAServerTooOldIsRefused() async {
        let server = StubServer()
        server.on("GET", ApiFixtures.Path.health, json: ApiFixtures.oldHealth)
        server.on("POST", ApiFixtures.Path.login, json: ApiFixtures.session)
        sut = LoginViewModel(defaults: defaults, networkService: CarbureNetworkService(session: server.session))
        sut.username = "alice"
        sut.password = "secret"

        await sut.login()

        XCTAssertFalse(sut.isAuthenticated)
        XCTAssertEqual(sut.errorMessage, LoginError.serverTooOld.errorDescription)
        XCTAssertTrue(server.requests(to: ApiFixtures.Path.login).isEmpty, "The password is not sent to it")
    }

    func testCheckServerCompatibility_ExplainsAnOldServerAtLaunch() async {
        let server = StubServer()
        server.on("GET", ApiFixtures.Path.health, json: ApiFixtures.oldDevHealth)
        sut = LoginViewModel(defaults: defaults, networkService: CarbureNetworkService(session: server.session))

        let compatible = await sut.checkServerCompatibility()

        XCTAssertFalse(compatible, "No automatic Face ID login")
        XCTAssertEqual(sut.serverCheck, .serverTooOld)
        XCTAssertEqual(sut.errorMessage, LoginError.serverTooOld.errorDescription)
    }

    func testCheckServerCompatibility_AcceptsASupportedOrUnreachableServer() async {
        let server = StubServer()
        server.on("GET", ApiFixtures.Path.health, json: ApiFixtures.health)
        sut = LoginViewModel(defaults: defaults, networkService: CarbureNetworkService(session: server.session))

        let supported = await sut.checkServerCompatibility()
        server.on("GET", ApiFixtures.Path.health, status: 500, json: ApiFixtures.serverFailure)
        let unreachable = await sut.checkServerCompatibility()

        XCTAssertTrue(supported)
        XCTAssertTrue(unreachable, "Left to the login, which explains it")
        XCTAssertFalse(sut.hasError)
    }

    func testCancelMfa_ClearsTheError() async {
        let server = StubServer()
        server.on("GET", ApiFixtures.Path.health, json: ApiFixtures.health)
        server.on("POST", ApiFixtures.Path.login, json: ApiFixtures.verifyChallenge)
        server.on("POST", ApiFixtures.Path.loginMfa, status: 401, json: ApiFixtures.unauthorized)
        sut = LoginViewModel(defaults: defaults, networkService: CarbureNetworkService(session: server.session))
        sut.username = "alice"
        sut.password = "secret"
        await sut.login()
        XCTAssertNotNil(sut.mfaChallenge)
        sut.mfaCode = "123456"
        await sut.submitMfaCode()
        XCTAssertTrue(sut.hasError)

        sut.cancelMfa()

        XCTAssertNil(sut.mfaChallenge)
        XCTAssertFalse(sut.hasError, "No error alert once back on the login form")
    }

    func testLogout_StopsTheAutomaticBiometricLogin() {
        sut.logout()

        XCTAssertFalse(sut.shouldStartBiometricLogin)
    }

    // MARK: - Server Selection Tests
    
    func testServerURL_DefaultsToBundledURL() {
        // When
        let vm = LoginViewModel(defaults: defaults)

        // Then
        XCTAssertEqual(vm.serverURL, Fixtures.defaultServerURL)
    }

    func testServerURL_IsRestoredFromUserDefaults() {
        // Given
        defaults.set(Fixtures.stagingServerURL, forKey: Fixtures.serverURLKey)

        // When
        let vm = LoginViewModel(defaults: defaults)

        // Then
        XCTAssertEqual(vm.serverURL, Fixtures.stagingServerURL)
    }

    // MARK: - Server Link Tests

    func testServerLink_ToAnotherServerWaitsForConfirmation() throws {
        let url = try XCTUnwrap(URL(string: "https://carbure.org/app/?server=https%3A%2F%2Fapi.example.com%2F&user=alice"))

        XCTAssertTrue(sut.open(url))
        XCTAssertEqual(sut.pendingServerLink?.serverURL, Fixtures.productionServerURL)
        XCTAssertEqual(sut.serverURL, Fixtures.defaultServerURL)

        sut.applyServerLink()

        XCTAssertNil(sut.pendingServerLink)
        XCTAssertEqual(sut.serverURL, Fixtures.productionServerURL)
        XCTAssertEqual(sut.username, "alice")
        XCTAssertEqual(defaults.string(forKey: Fixtures.serverURLKey), Fixtures.productionServerURL)
    }

    func testServerLink_CanBeDismissed() throws {
        let url = try XCTUnwrap(URL(string: "https://carbure.org/app/?server=https://api.example.com/"))
        sut.open(url)
        sut.dismissServerLink()

        XCTAssertNil(sut.pendingServerLink)
        XCTAssertEqual(sut.serverURL, Fixtures.defaultServerURL)
    }

    func testServerLink_ToTheCurrentServerIsAppliedAtOnce() throws {
        let url = try XCTUnwrap(URL(string: "https://carbure.org/app/?server=http://192.168.2.2:3002/api"))
        sut.open(url)

        XCTAssertNil(sut.pendingServerLink)
        XCTAssertEqual(sut.serverURL, Fixtures.defaultServerURL)
    }

    func testServerLink_IgnoresOtherLinks() throws {
        XCTAssertFalse(sut.open(try XCTUnwrap(URL(string: "https://carbure.org/fonctionnalites/"))))
        XCTAssertNil(sut.pendingServerLink)
    }

    // MARK: - Server Test Tests

    func testServerCheck_StartsIdle() {
        XCTAssertEqual(sut.serverCheck, .idle)
    }

    func testServerCheck_InvalidURLIsNotTested() async {
        sut.serverURL = "not a url"

        await sut.testServer()

        XCTAssertEqual(sut.serverCheck, .idle)
    }

    func testServerCheck_UnreachableServerIsReported() async {
        // The stubbed server answers 404 to any route it was not given
        sut = LoginViewModel(defaults: defaults, networkService: CarbureNetworkService(session: StubServer().session))
        sut.serverURL = Fixtures.productionServerURL

        await sut.testServer()

        XCTAssertEqual(sut.serverCheck, .unreachable)
    }

    // MARK: - Helpers

    /// A view model talking to `server`, with the keychain and the biometrics of the tests.
    private func makeSUT(_ server: StubServer) -> LoginViewModel {
        LoginViewModel(
            defaults: defaults,
            networkService: CarbureNetworkService(session: server.session),
            keychainService: keychain,
            biometricService: biometrics
        )
    }

    /// A server accepting the login, `mfa` answering the login when given.
    private func loginServer(login: String = ApiFixtures.session) -> StubServer {
        let server = StubServer()
        server.on("GET", ApiFixtures.Path.health, json: ApiFixtures.health)
        server.on("POST", ApiFixtures.Path.login, json: login)
        return server
    }

    /// Credentials saved for the biometric login on the server of the form.
    private func saveCredentials(server: String? = nil) {
        keychain.saveCredentials(
            username: Fixtures.username,
            password: Fixtures.password,
            server: server ?? ServerLink.normalized(sut.serverURL)
        )
        sut.isBiometricEnabled = true
    }

    /// Fill the form and get to the code of the second factor.
    private func startMfaLogin(_ server: StubServer) async {
        sut = makeSUT(server)
        sut.username = Fixtures.username
        sut.password = Fixtures.password
        await sut.login()
        sut.mfaCode = Fixtures.mfaCode
    }

    // MARK: - Second Factor Tests

    func testMfa_WithRecoveryCodesOpensTheSessionOnceTheyAreKept() async {
        let server = loginServer(login: ApiFixtures.verifyChallenge)
        server.on("POST", ApiFixtures.Path.loginMfa, json: ApiFixtures.mfaSession)
        await startMfaLogin(server)
        XCTAssertTrue(sut.isMfaCodeValid)

        await sut.submitMfaCode()

        XCTAssertNil(sut.mfaChallenge)
        XCTAssertTrue(sut.hasRecoveryCodes)
        XCTAssertFalse(sut.isAuthenticated, "The codes are shown first")

        sut.acknowledgeRecoveryCodes()

        XCTAssertFalse(sut.hasRecoveryCodes)
        XCTAssertTrue(sut.isAuthenticated)
        XCTAssertEqual(defaults.string(forKey: Fixtures.usernameKey), Fixtures.username)
    }

    func testMfa_WithoutRecoveryCodesOpensTheSession() async {
        let server = loginServer(login: ApiFixtures.verifyChallenge)
        server.on("POST", ApiFixtures.Path.loginMfa, json: ApiFixtures.session)
        await startMfaLogin(server)

        await sut.submitMfaCode()

        XCTAssertTrue(sut.isAuthenticated)
    }

    func testMfa_AShortCodeIsNotSent() async {
        let server = loginServer(login: ApiFixtures.verifyChallenge)
        await startMfaLogin(server)
        sut.mfaCode = "12"

        await sut.submitMfaCode()

        XCTAssertTrue(server.requests(to: ApiFixtures.Path.loginMfa).isEmpty)
    }

    func testMfa_AWrongCodeIsAskedAgain() async {
        let server = loginServer(login: ApiFixtures.verifyChallenge)
        server.on("POST", ApiFixtures.Path.loginMfa, status: 401, json: ApiFixtures.unauthorized)
        await startMfaLogin(server)

        await sut.submitMfaCode()

        XCTAssertNotNil(sut.mfaChallenge)
        XCTAssertEqual(sut.mfaCode, "")
        XCTAssertTrue(sut.hasError)
    }

    func testMfa_AnExpiredChallengeGoesBackToTheForm() async {
        let server = loginServer(login: ApiFixtures.verifyChallenge)
        server.on("POST", ApiFixtures.Path.loginMfa, status: 403, json: Fixtures.expired)
        await startMfaLogin(server)

        await sut.submitMfaCode()

        XCTAssertNil(sut.mfaChallenge)
        XCTAssertEqual(sut.errorMessage, NSLocalizedString("The login has expired. Please sign in again", comment: ""))
    }

    func testMfa_ALockedAccountGoesBackToTheForm() async {
        let server = loginServer(login: ApiFixtures.verifyChallenge)
        server.on("POST", ApiFixtures.Path.loginMfa, status: 423, json: Fixtures.locked)
        await startMfaLogin(server)

        await sut.submitMfaCode()

        XCTAssertNil(sut.mfaChallenge)
        XCTAssertTrue(sut.hasError)
    }

    func testMfa_AnUnreachableServerKeepsTheChallenge() async {
        let server = loginServer(login: ApiFixtures.verifyChallenge)
        await startMfaLogin(server)
        server.goOffline()

        await sut.submitMfaCode()

        XCTAssertNotNil(sut.mfaChallenge)
        XCTAssertEqual(sut.errorMessage, NSLocalizedString("Unable to connect to server. Please check the URL and your connection", comment: ""))
    }

    // MARK: - Login Answer Tests

    func testLogin_AnUnreadableAnswerIsReported() async {
        let server = loginServer(login: "{}")
        sut = makeSUT(server)
        sut.username = Fixtures.username
        sut.password = Fixtures.password

        await sut.login()

        XCTAssertFalse(sut.isAuthenticated)
        XCTAssertEqual(sut.errorMessage, NetworkError.unexpectedResponse.localizedDescription)
    }

    func testLogin_WithBiometricsEnabledSavesTheCredentialsForThisServer() async {
        sut = makeSUT(loginServer())
        sut.isBiometricEnabled = true
        sut.username = " \(Fixtures.username) "
        sut.password = Fixtures.password

        await sut.login()

        let credentials = keychain.getCredentials()
        XCTAssertEqual(credentials?.username, Fixtures.username)
        XCTAssertEqual(credentials?.password, Fixtures.password)
        XCTAssertEqual(credentials?.server, ServerLink.normalized(sut.serverURL))
        XCTAssertTrue(sut.canUseBiometricLogin)
        XCTAssertTrue(sut.shouldStartBiometricLogin)
    }

    // MARK: - Biometric Login Tests

    func testBiometricLogin_SignsInWithTheSavedCredentials() async throws {
        let server = loginServer()
        sut = makeSUT(server)
        saveCredentials()

        await sut.loginWithBiometrics()

        XCTAssertTrue(sut.isAuthenticated)
        XCTAssertEqual(sut.username, Fixtures.username)
        let body = try XCTUnwrap(server.requests(to: ApiFixtures.Path.login).first?.jsonBody)
        XCTAssertEqual(body["username"] as? String, Fixtures.username)
        XCTAssertEqual(body["password"] as? String, Fixtures.password)
    }

    func testBiometricLogin_WithoutSavedCredentialsIsNotAvailable() async {
        sut.isBiometricEnabled = true

        await sut.loginWithBiometrics()

        XCTAssertFalse(sut.canUseBiometricLogin)
        XCTAssertEqual(sut.errorMessage, NSLocalizedString("Biometric login is not available", comment: ""))
    }

    func testBiometricLogin_CancelledByTheUserSaysNothing() async {
        let server = loginServer()
        sut = makeSUT(server)
        saveCredentials()
        biometrics.outcome = .failure(BiometricAuthService.BiometricError.userCancelled)

        await sut.loginWithBiometrics()

        XCTAssertFalse(sut.isAuthenticated)
        XCTAssertFalse(sut.hasError)
        XCTAssertTrue(server.requests(to: ApiFixtures.Path.login).isEmpty)
    }

    func testBiometricLogin_FailedIsReported() async {
        sut = makeSUT(loginServer())
        saveCredentials()
        biometrics.outcome = .failure(BiometricAuthService.BiometricError.authenticationFailed)

        await sut.loginWithBiometrics()

        XCTAssertFalse(sut.isAuthenticated)
        XCTAssertEqual(sut.errorMessage, BiometricAuthService.BiometricError.authenticationFailed.localizedDescription)
    }

    func testBiometricLogin_NotRecognizedStaysOnTheForm() async {
        sut = makeSUT(loginServer())
        saveCredentials()
        biometrics.outcome = .success(false)

        await sut.loginWithBiometrics()

        XCTAssertFalse(sut.isAuthenticated)
        XCTAssertFalse(sut.isLoading)
        XCTAssertFalse(sut.hasError)
    }

    func testBiometricLogin_NeverSendsThePasswordToAnotherServer() async {
        let server = loginServer()
        sut = makeSUT(server)
        saveCredentials(server: Fixtures.productionServerURL)

        await sut.loginWithBiometrics()

        XCTAssertFalse(sut.isAuthenticated)
        XCTAssertTrue(sut.hasError)
        XCTAssertTrue(server.requests(to: ApiFixtures.Path.login).isEmpty)
    }

    func testBiometricLogin_RefusedCredentialsAreForgotten() async {
        let server = StubServer()
        server.on("GET", ApiFixtures.Path.health, json: ApiFixtures.health)
        server.on("POST", ApiFixtures.Path.login, status: 401, json: ApiFixtures.unauthorized)
        sut = makeSUT(server)
        saveCredentials()

        await sut.loginWithBiometrics()

        XCTAssertFalse(sut.isAuthenticated)
        XCTAssertNil(keychain.getCredentials())
    }

    func testBiometricAuth_CanBeEnabledOnlyWhenAvailable() {
        biometrics.type = .none
        sut.enableBiometricAuth()
        XCTAssertFalse(sut.isBiometricEnabled)
        XCTAssertTrue(sut.hasError)

        biometrics.type = .faceID
        sut.enableBiometricAuth()
        XCTAssertTrue(sut.isBiometricEnabled)
        XCTAssertEqual(sut.biometricType, .faceID)
    }

    func testBiometricAuth_DisabledForgetsTheCredentials() {
        saveCredentials()

        sut.disableBiometricAuth()

        XCTAssertFalse(sut.isBiometricEnabled)
        XCTAssertNil(keychain.getCredentials())
    }

    // MARK: - Demo Tests

    func testDemo_OpensASessionWithoutThePassword() async {
        sut = makeSUT(loginServer())
        sut.password = Fixtures.password

        await sut.startDemo()

        XCTAssertTrue(sut.isAuthenticated)
        XCTAssertEqual(sut.password, "")
    }

    func testDemo_UnavailableIsReported() async {
        let server = StubServer()
        server.goOffline()
        sut = makeSUT(server)

        await sut.startDemo()

        XCTAssertFalse(sut.isAuthenticated)
        XCTAssertEqual(sut.errorMessage, NSLocalizedString("The demo server is not available. Please try again later", comment: ""))
    }

    // MARK: - Server Change Tests

    func testChangeServer_ToAnotherServerEndsTheSessionAndForgetsThePassword() async {
        sut = makeSUT(loginServer())
        sut.username = Fixtures.username
        sut.password = Fixtures.password
        await sut.login()
        saveCredentials()

        sut.changeServer(to: Fixtures.productionServerURL)

        XCTAssertFalse(sut.isAuthenticated)
        XCTAssertNil(keychain.getCredentials())
        XCTAssertEqual(sut.serverURL, Fixtures.productionServerURL)
        XCTAssertEqual(defaults.string(forKey: Fixtures.serverURLKey), Fixtures.productionServerURL)
    }

    func testChangeServer_IgnoresAnInvalidURL() {
        sut.changeServer(to: "not a url")

        XCTAssertEqual(sut.serverURL, Fixtures.defaultServerURL)
    }

    func testServerLink_ToAnotherServerEndsTheSession() async throws {
        sut = makeSUT(loginServer())
        sut.username = Fixtures.username
        sut.password = Fixtures.password
        await sut.login()
        saveCredentials()

        sut.open(try XCTUnwrap(URL(string: "https://carbure.org/app/?server=https://api.example.com/")))
        sut.applyServerLink()

        XCTAssertFalse(sut.isAuthenticated)
        XCTAssertNil(keychain.getCredentials())
    }

    func testServerCheck_ReachableServerGivesItsVersion() async {
        let server = StubServer()
        server.on("GET", ApiFixtures.Path.health, json: ApiFixtures.health)
        sut = makeSUT(server)

        await sut.testServer()

        XCTAssertEqual(sut.serverCheck, .reachable(version: "1.13.0"))
        sut.clearError()
        XCTAssertFalse(sut.hasError)
    }
}

// MARK: - Fake Biometrics

/// Face ID answering what the test chose.
private final class FakeBiometrics: BiometricAuthenticating, @unchecked Sendable {
    var type: BiometricAuthService.BiometricType = .faceID
    var outcome: Result<Bool, Error> = .success(true)

    var biometricType: BiometricAuthService.BiometricType { type }
    var isBiometricAvailable: Bool { type != .none }

    func authenticate(reason: String) async throws -> Bool {
        try outcome.get()
    }
}
