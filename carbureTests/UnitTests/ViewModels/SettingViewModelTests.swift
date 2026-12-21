//
//  SettingViewModelTests.swift
//  carbureTests
//
//  Created by Claude Code on December 2026.
//

import XCTest
@testable import carbure

/// The test push notification of the settings, sent by the server to the devices of the user.
@MainActor
final class SettingViewModelTests: XCTestCase {

    // MARK: - Fixtures

    private enum Fixtures {
        static let token = "jwt"
        static let delivered = #"{"device-token":{"success":true,"status":"200"}}"#
        static let refused = #"{"device-token":{"success":false,"status":"410","error":"Unregistered"}}"#
        static let noDevice = "[]"
    }

    // MARK: - Helpers

    private func makeSUT(_ server: StubServer, signedIn: Bool = true) -> SettingViewModel {
        let network = CarbureNetworkService(session: server.session)
        if signedIn { network.setSessionToken(Fixtures.token) }
        return SettingViewModel(networkService: network)
    }

    // MARK: - Tests

    func testServerPush_IsReadFromTheNotificationSettingsWhenSignedIn() async {
        let server = StubServer()
        server.on("GET", "user/notifications", json: #"{"preferences":{},"push_available":false}"#)
        let sut = makeSUT(server)

        await sut.loadServerPush()
        XCTAssertEqual(sut.serverPushAvailable, false)

        let signedOut = makeSUT(server, signedIn: false)
        await signedOut.loadServerPush()
        XCTAssertNil(signedOut.serverPushAvailable)

        let unreadable = makeSUT(StubServer())
        await unreadable.loadServerPush()
        XCTAssertNil(unreadable.serverPushAvailable)
    }

    func testPush_DeliveredSucceeds() async {
        let server = StubServer()
        server.on("POST", ApiFixtures.Path.testPush, json: Fixtures.delivered)
        let sut = makeSUT(server)

        await sut.sendTestPushNotification()

        XCTAssertEqual(sut.pushTestResult, .success)
        XCTAssertFalse(sut.isSendingPush)
        sut.clearPushTestResult()
        XCTAssertNil(sut.pushTestResult)
    }

    func testPush_RefusedGivesTheReasonOfThePushService() async {
        let server = StubServer()
        server.on("POST", ApiFixtures.Path.testPush, json: Fixtures.refused)
        let sut = makeSUT(server)

        await sut.sendTestPushNotification()

        guard case .failure(let message) = sut.pushTestResult else { return XCTFail("Expected a failure") }
        XCTAssertTrue(message.contains("Unregistered"))
    }

    func testPush_WithoutDeviceSaysSo() async {
        let server = StubServer()
        server.on("POST", ApiFixtures.Path.testPush, json: Fixtures.noDevice)
        let sut = makeSUT(server)

        await sut.sendTestPushNotification()

        XCTAssertEqual(sut.pushTestResult, SettingViewModel.outcome(of: []))
        XCTAssertNotEqual(sut.pushTestResult, .success)
    }

    func testPush_FailedRequestIsReported() async {
        let server = StubServer()
        server.on("POST", ApiFixtures.Path.testPush, status: 500, json: ApiFixtures.serverFailure)
        let sut = makeSUT(server)

        await sut.sendTestPushNotification()

        XCTAssertEqual(sut.pushTestResult, .failure(NSLocalizedString("Failed to send notification", comment: "")))
    }

    func testPush_WithoutASessionIsNotSent() async {
        let server = StubServer()
        let sut = makeSUT(server, signedIn: false)

        await sut.sendTestPushNotification()

        XCTAssertTrue(server.requests().isEmpty)
        XCTAssertEqual(sut.pushTestResult, .failure(NSLocalizedString("Failed to send notification", comment: "")))
        _ = sut.hasDeviceToken
    }
}
