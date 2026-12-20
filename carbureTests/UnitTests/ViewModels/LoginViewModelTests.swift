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

    private enum Fixtures {
        static let suiteName = "com.carbure.tests.login"
        static let defaultServerURL = "http://192.168.2.2:3002/api/"
        static let stagingServerURL = "https://staging.example.com/api/"
        static let productionServerURL = "https://api.example.com/"
        static let serverURLKey = "serverURL"
        static let usernameKey = "savedUsername"
    }

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()
        UserDefaults.standard.removePersistentDomain(forName: Fixtures.suiteName)
        defaults = UserDefaults(suiteName: Fixtures.suiteName)
        sut = LoginViewModel(defaults: defaults)
    }

    override func tearDown() async throws {
        sut = nil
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
}
