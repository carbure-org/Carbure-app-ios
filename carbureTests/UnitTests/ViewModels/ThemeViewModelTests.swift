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

    // MARK: - Profile

    private enum Fixtures {
        static let token = "jwt"
        static let profilePath = "user/me"
        static let userPath = "user"
        static let darkProfile = #"{"id":7,"theme":"dark"}"#
        static let profileWithoutTheme = #"{"id":7}"#
        static let migrationPending = #"{"error":"Migration pending","code":409}"#
    }

    private func makeSUT(_ server: StubServer, signedIn: Bool = true) -> ThemeViewModel {
        let network = CarbureNetworkService(session: server.session)
        if signedIn { network.setSessionToken(Fixtures.token) }
        return ThemeViewModel(defaults: defaults, networkService: network)
    }

    func testRefresh_AppliesTheThemeOfTheProfile() async {
        let server = StubServer()
        server.on("GET", Fixtures.profilePath, json: Fixtures.darkProfile)
        let sut = makeSUT(server)

        let profile = await sut.refresh()

        XCTAssertEqual(profile?.id, 7)
        XCTAssertEqual(sut.theme, .dark)
    }

    func testRefresh_KeepsTheThemeWhenTheProfileHasNone() async {
        let server = StubServer()
        server.on("GET", Fixtures.profilePath, json: Fixtures.profileWithoutTheme)
        let sut = makeSUT(server)

        await sut.refresh()

        XCTAssertEqual(sut.theme, .system)
    }

    func testRefresh_WithoutASessionOrAProfileReadsNothing() async {
        let server = StubServer()
        let signedOut = makeSUT(server, signedIn: false)
        let unreachable = makeSUT(server)

        let withoutSession = await signedOut.refresh()
        let failed = await unreachable.refresh()

        XCTAssertNil(withoutSession)
        XCTAssertNil(failed)
    }

    func testSelect_SavesTheThemeInTheProfile() async {
        let server = StubServer()
        server.on("GET", Fixtures.profilePath, json: Fixtures.profileWithoutTheme)
        server.on("PUT", Fixtures.userPath)
        let sut = makeSUT(server)

        await sut.select(.light)

        let saved = server.requests(to: Fixtures.userPath).first
        XCTAssertEqual(saved?.method, "PUT")
        XCTAssertEqual(saved?.query["theme"], "light")
        XCTAssertNil(sut.saveError)
        XCTAssertFalse(sut.isSaving)
    }

    func testSelect_ServerWithoutTheMigrationKeepsTheThemeOnTheDevice() async {
        let server = StubServer()
        server.on("GET", Fixtures.profilePath, json: Fixtures.profileWithoutTheme)
        server.on("PUT", Fixtures.userPath, status: 409, json: Fixtures.migrationPending)
        let sut = makeSUT(server)

        await sut.select(.dark)

        XCTAssertEqual(sut.theme, .dark)
        XCTAssertEqual(sut.saveError, NSLocalizedString(
            "The theme is kept on this device: the server must apply its database migrations to save it.", comment: ""))
    }

    func testSelect_FailedSaveIsReportedAndForgottenAtTheEndOfTheSession() async {
        let server = StubServer()
        server.goOffline()
        let sut = makeSUT(server)

        await sut.select(.dark)

        XCTAssertEqual(sut.saveError, NSLocalizedString(
            "The theme is kept on this device but could not be saved on the server.", comment: ""))
        sut.sessionEnded()
        XCTAssertNil(sut.saveError)
    }

    func testSelect_TheSameThemeSendsNothing() async {
        let server = StubServer()
        let sut = makeSUT(server)

        await sut.select(.system)

        XCTAssertTrue(server.requests().isEmpty)
    }

    func testTheme_HasATitleAnIconAndAScheme() {
        for theme in AppTheme.allCases {
            XCTAssertFalse(theme.title.isEmpty)
            XCTAssertFalse(theme.iconName.isEmpty)
            XCTAssertEqual(theme.id, theme.rawValue)
        }
        XCTAssertEqual(AppTheme.light.colorScheme, .light)
        XCTAssertEqual(UserProfile(id: 2, theme: .light).theme, .light)
    }
}
