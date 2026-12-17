//
//  ThemeViewModelTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on October 2026.
//

import SwiftUI
import XCTest
@testable import carbure

@MainActor
final class ThemeViewModelTests: XCTestCase {

    private let suiteName = "com.carbure.tests.theme"
    private var defaults: UserDefaults!

    override func setUp() async throws {
        try await super.setUp()
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() async throws {
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
        defaults = nil
        try await super.tearDown()
    }

    func testTheme_FollowsTheSystemByDefault() {
        let sut = ThemeViewModel(defaults: defaults)
        XCTAssertEqual(sut.theme, .system)
        XCTAssertNil(sut.theme.colorScheme)
    }

    func testTheme_ChosenIsKeptOnTheDevice() async {
        let sut = ThemeViewModel(defaults: defaults)
        await sut.select(.dark)

        XCTAssertEqual(sut.theme, .dark)
        XCTAssertEqual(sut.theme.colorScheme, .dark)
        XCTAssertEqual(ThemeViewModel(defaults: defaults).theme, .dark)
    }

    func testProfile_ReadsTheThemeAndIgnoresAnUnknownOne() throws {
        let decoder = JSONDecoder()
        let dark = try decoder.decode(UserProfile.self, from: Data(#"{"id":"3","username":"bob","theme":"dark"}"#.utf8))
        XCTAssertEqual(dark.id, 3)
        XCTAssertEqual(dark.theme, .dark)

        let unknown = try decoder.decode(UserProfile.self, from: Data(#"{"id":3,"theme":"sepia"}"#.utf8))
        XCTAssertNil(unknown.theme)
        let older = try decoder.decode(UserProfile.self, from: Data(#"{"id":3}"#.utf8))
        XCTAssertNil(older.theme)
    }
}
