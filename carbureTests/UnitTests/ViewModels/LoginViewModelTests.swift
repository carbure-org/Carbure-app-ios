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
    
    // MARK: - Setup & Teardown
    
    override func setUp() {
        super.setUp()
        sut = LoginViewModel()
    }
    
    override func tearDown() {
        sut = nil
        super.tearDown()
    }
    
    // MARK: - Initialization Tests
    
    func testInit_SetsDefaultValues() {
        // Then
        XCTAssertEqual(sut.username, "")
        XCTAssertEqual(sut.password, "")
        XCTAssertEqual(sut.server, "Production")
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
    
    func testServer_CanBeChanged() {
        // When
        sut.server = "Staging"
        
        // Then
        XCTAssertEqual(sut.server, "Staging")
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
    
    func testLogin_CanBeCalled() {
        // Given
        sut.username = "test@example.com"
        sut.password = "password123"
        
        // When/Then - Ne devrait pas crasher
        sut.login()
        
        // Test passed if no crash occurs
        XCTAssertTrue(true)
    }
    
    func testLogin_WithEmptyCredentials_CanBeCalled() {
        // Given
        sut.username = ""
        sut.password = ""
        
        // When/Then - Ne devrait pas crasher
        sut.login()
        
        // Test passed if no crash occurs
        XCTAssertTrue(true)
    }
    
    // MARK: - Server Selection Tests
    
    func testServer_DefaultIsProduction() {
        // When
        let vm = LoginViewModel()
        
        // Then
        XCTAssertEqual(vm.server, "Production")
    }
    
    func testServer_CanBeSetToStaging() {
        // When
        sut.server = "Staging"
        
        // Then
        XCTAssertEqual(sut.server, "Staging")
    }
    
    func testServer_CanBeSetToProduction() {
        // Given
        sut.server = "Staging"
        
        // When
        sut.server = "Production"
        
        // Then
        XCTAssertEqual(sut.server, "Production")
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
        sut.server = "Staging"
        
        // Then
        XCTAssertEqual(sut.username, "user@example.com")
        XCTAssertEqual(sut.password, "password123")
        XCTAssertEqual(sut.server, "Staging")
    }
    
    func testPropertyChanges_CanBeRepeated() {
        // When
        sut.username = "first@example.com"
        sut.username = "second@example.com"
        sut.username = "third@example.com"
        
        // Then
        XCTAssertEqual(sut.username, "third@example.com")
    }
}
