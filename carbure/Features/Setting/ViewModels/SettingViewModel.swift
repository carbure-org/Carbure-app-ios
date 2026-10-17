//
//  SettingViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on September 2026.
//

import Foundation
import SwiftUI
import OSLog
import UserNotifications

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

    // MARK: - Properties

    private let networkService = CarbureNetworkService.shared
    private let deviceService = DeviceService.shared

    // MARK: - Constants

    private enum Strings {
        static let pushFailed = NSLocalizedString("Failed to send notification", comment: "Push failed message")
        static let noDevice = NSLocalizedString("No device is registered for the notifications. Sign in again with notifications allowed", comment: "Push without device message")
        static func pushRefused(_ reason: String) -> String {
            String(format: NSLocalizedString("The notification was not sent: %@", comment: "Push refused by the push service"), reason)
        }
        static let demoPushTitle = NSLocalizedString("Carbure", comment: "App name")
        static let demoPushBody = NSLocalizedString(
            "This is a demo notification. With your server, Carbure alerts you about your budgets.",
            comment: "Demo push notification body"
        )
    }

    // MARK: - Computed Properties

    /// Whether this device has an APNs token, i.e. whether a test push can be requested.
    var hasDeviceToken: Bool {
        deviceService.deviceToken != nil || networkService.isDemoMode
    }

    // MARK: - Public Methods

    /// Ask the server to send a test push notification to this device.
    func sendTestPushNotification() async {
        guard networkService.isAuthenticated else {
            pushTestResult = .failure(Strings.pushFailed)
            return
        }

        isSendingPush = true
        pushTestResult = nil

        do {
            if networkService.isDemoMode {
                try await showDemoNotification()
                pushTestResult = .success
            } else {
                pushTestResult = Self.outcome(of: try await networkService.sendTestPushNotification())
            }
        } catch {
            Logger.viewCycle.error("Test push notification failed: \(error.localizedDescription)")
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

    /// Post a local notification standing in for the server push in demo mode.
    private func showDemoNotification() async throws {
        let center = UNUserNotificationCenter.current()
        guard try await center.requestAuthorization(options: [.alert, .sound, .badge]) else {
            throw DemoPushError.notAuthorized
        }
        let content = UNMutableNotificationContent()
        content.title = Strings.demoPushTitle
        content.body = Strings.demoPushBody
        content.sound = .default
        try await center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }

    /// Clear the displayed outcome of the last request.
    func clearPushTestResult() {
        pushTestResult = nil
    }
}

// MARK: - Demo Push Error

private enum DemoPushError: Error {
    case notAuthorized
}
