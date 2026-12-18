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
        // Then
        XCTAssertEqual(sut.username, "")
        XCTAssertEqual(sut.password, "")
        XCTAssertEqual(sut.serverURL, Fixtures.defaultServerURL)
    }
    
    // MARK: - Property Tests
    
    func testUsername_CanBeSet() {
        // When
        sut.username = "testuser@example.com"
        
        // Then
        XCTAssertEqual(sut.username, "testuser@example.com")
    }
    
    func testPassword_CanBeSet() {
        // When
        sut.password = "SecurePassword123"
        
        // Then
        XCTAssertEqual(sut.password, "SecurePassword123")
    }
    
    func testServerURL_CanBeChanged() {
        // When
        sut.serverURL = Fixtures.stagingServerURL

        // Then
        XCTAssertEqual(sut.serverURL, Fixtures.stagingServerURL)
    }
    
    // MARK: - Validation Tests
    
    func testUsername_WithEmptyString_IsAllowed() {
        // When
        sut.username = ""
        
        // Then
        XCTAssertEqual(sut.username, "")
    }
    
    func testPassword_WithEmptyString_IsAllowed() {
        // When
        sut.password = ""
        
        // Then
        XCTAssertEqual(sut.password, "")
    }
    
    func testUsername_WithSpecialCharacters_IsAllowed() {
        // When
        sut.username = "user+test@example.com"
        
        // Then
        XCTAssertEqual(sut.username, "user+test@example.com")
    }
    
    func testPassword_WithSpecialCharacters_IsAllowed() {
        // When
        sut.password = "P@ssw0rd!2023"
        
        // Then
        XCTAssertEqual(sut.password, "P@ssw0rd!2023")
    }
    
    // MARK: - Login Method Tests
    
    func testLogin_CanBeCalled() async {
        // Given
        sut.username = "test@example.com"
        sut.password = "password123"
        
        // When/Then - Ne devrait pas crasher
        await sut.login()
        
        // Test passed if no crash occurs
        XCTAssertTrue(true)
    }
    
    func testLogin_WithEmptyCredentials_CanBeCalled() async {
        // Given
        sut.username = ""
        sut.password = ""
        
        // When/Then - Ne devrait pas crasher
        await sut.login()
        
        // Test passed if no crash occurs
        XCTAssertTrue(true)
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

    func testServerURL_CanBeSetBackToProduction() {
        // Given
        sut.serverURL = Fixtures.stagingServerURL

        // When
        sut.serverURL = Fixtures.productionServerURL

        // Then
        XCTAssertEqual(sut.serverURL, Fixtures.productionServerURL)
    }
    
    // MARK: - Edge Cases
    
    func testUsername_WithWhitespace_IsPreserved() {
        // When
        sut.username = " user@example.com "
        
        // Then
        XCTAssertEqual(sut.username, " user@example.com ")
    }
    
    func testPassword_WithWhitespace_IsPreserved() {
        // When
        sut.password = " password123 "
        
        // Then
        XCTAssertEqual(sut.password, " password123 ")
    }
    
    func testUsername_WithVeryLongString_IsAllowed() {
        // When
        let longUsername = String(repeating: "a", count: 1000)
        sut.username = longUsername
        
        // Then
        XCTAssertEqual(sut.username.count, 1000)
    }
    
    func testPassword_WithVeryLongString_IsAllowed() {
        // When
        let longPassword = String(repeating: "x", count: 1000)
        sut.password = longPassword
        
        // Then
        XCTAssertEqual(sut.password.count, 1000)
    }
    
    // MARK: - Multiple Property Changes Tests
    
    func testMultiplePropertyChanges_AreAllPreserved() {
        // When
        sut.username = "user@example.com"
        sut.password = "password123"
        sut.serverURL = Fixtures.stagingServerURL

        // Then
        XCTAssertEqual(sut.username, "user@example.com")
        XCTAssertEqual(sut.password, "password123")
        XCTAssertEqual(sut.serverURL, Fixtures.stagingServerURL)
    }
    
    func testPropertyChanges_CanBeRepeated() {
        // When
        sut.username = "first@example.com"
        sut.username = "second@example.com"
        sut.username = "third@example.com"
        
        // Then
        XCTAssertEqual(sut.username, "third@example.com")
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
        sut.serverURL = "http://127.0.0.1:1/api/"

        await sut.testServer()

        XCTAssertEqual(sut.serverCheck, .unreachable)
    }
}
