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
    }

    // MARK: - Computed Properties

    /// Whether this device has an APNs token, i.e. whether a test push can be requested.
    var hasDeviceToken: Bool {
        deviceService.deviceToken != nil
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
            try await networkService.sendTestPushNotification()
            pushTestResult = .success
        } catch {
            Logger.viewCycle.error("Test push notification failed: \(error.localizedDescription)")
            pushTestResult = .failure(Strings.pushFailed)
        }

        isSendingPush = false
    }

    /// Clear the displayed outcome of the last request.
    func clearPushTestResult() {
        pushTestResult = nil
    }
}
