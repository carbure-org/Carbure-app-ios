//
//  SettingViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on September 2026.
//

import Foundation
import SwiftUI
import OSLog

// MARK: - Push Test Result

/// Outcome of a test push notification request.
enum PushTestResult: Equatable {
    case success
    case failure(String)
}

// MARK: - Setting ViewModel

/// ViewModel backing the settings screen.
///
/// Responsibilities:
/// - Test the typed server.
/// - Expose the state of the test push notification request.
/// - Route the request through `CarbureNetworkService` rather than letting the view
///   build its own `URLRequest`, so base URL normalization and auth headers are shared.
@MainActor
final class SettingViewModel: ObservableObject {

    // MARK: - Published Properties

    /// Whether a test push notification request is in flight.
    @Published private(set) var isSendingPush = false
    /// Outcome of the last test push notification request, if any.
    @Published private(set) var pushTestResult: PushTestResult?

    /// Whether the server can send push notifications: `false` when its administrator has not
    /// configured the service, `nil` while unknown (signed out, not read yet or not readable).
    @Published private(set) var serverPushAvailable: Bool?

    /// Result of the last test of the typed server, reset when it changes.
    @Published private(set) var serverCheck: ServerCheck = .idle

    // MARK: - Properties

    /// Server of the test in progress or of its result.
    private var testedServer: String?
    private let networkService: CarbureNetworkService
    private let deviceService = DeviceService.shared

    // MARK: - Initialization

    /// - Parameter networkService: The shared service in the app, one answered by a
    ///   stubbed server in the tests.
    init(networkService: CarbureNetworkService = .shared) {
        self.networkService = networkService
    }

    // MARK: - Constants

    private enum Strings {
        static let pushFailed = NSLocalizedString("Failed to send notification", comment: "Push failed message")
        static let noDevice = NSLocalizedString("No device is registered for the notifications. Sign in again with notifications allowed", comment: "Push without device message")
        static func pushRefused(_ reason: String) -> String {
            String(format: NSLocalizedString("The notification was not sent: %@", comment: "Push refused by the push service"), reason)
        }
    }

    // MARK: - Computed Properties

    /// Whether this device has an APNs token, i.e. whether a test push can be requested.
    var hasDeviceToken: Bool {
        deviceService.deviceToken != nil
    }

    // MARK: - Public Methods

    /// Test the server at `url`, without saving it.
    func testServer(_ url: String) async {
        guard ServerConfiguration.isValidServerURL(url), serverCheck != .checking else { return }
        testedServer = url
        serverCheck = .checking
        let result = await networkService.checkServer(url)
        // The URL may have been edited while the server was answering
        if testedServer == url { serverCheck = result }
    }

    /// Forget the result of the test: it was about another URL than the one now typed.
    func clearServerCheck() {
        testedServer = nil
        serverCheck = .idle
    }

    /// Read whether the server can send push notifications, to offer the test only then.
    func loadServerPush() async {
        guard networkService.isAuthenticated else { return }
        do {
            serverPushAvailable = try await networkService.fetchNotificationSettings().pushAvailable
        } catch {
            Logger.app.error("Push availability of the server not read: \(error.localizedDescription)")
        }
    }

    /// Ask the server to send a test push notification to this device.
    func sendTestPushNotification() async {
        guard networkService.isAuthenticated else {
            pushTestResult = .failure(Strings.pushFailed)
            return
        }

        isSendingPush = true
        pushTestResult = nil

        do {
            pushTestResult = Self.outcome(of: try await networkService.sendTestPushNotification())
        } catch {
            Logger.app.error("Test push notification failed: \(error.localizedDescription)")
            pushTestResult = .failure(Strings.pushFailed)
        }

        isSendingPush = false
    }

    /// Outcome of a test push from the result of each device of the user.
    static func outcome(of results: [PushDeviceResult]) -> PushTestResult {
        if results.isEmpty { return .failure(Strings.noDevice) }
        if results.contains(where: \.success) { return .success }
        let reason = results.compactMap { $0.error ?? $0.status }.first ?? Strings.pushFailed
        return .failure(Strings.pushRefused(reason))
    }

    /// Clear the displayed outcome of the last request.
    func clearPushTestResult() {
        pushTestResult = nil
    }
}
