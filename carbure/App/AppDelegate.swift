//
//  AppDelegate.swift
//  carbure
//
//  Created by Claude Code on February 2026.
//

import UIKit
import UserNotifications
import OSLog

/// AppDelegate for handling push notifications and app lifecycle events.
class AppDelegate: NSObject, UIApplicationDelegate {

    // MARK: - Application Lifecycle

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Request push notification permissions
        registerForPushNotifications()
        return true
    }

    // MARK: - Push Notification Registration

    private func registerForPushNotifications() {
        Logger.viewCycle.info("Requesting push notification authorization...")

        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                Logger.viewCycle.error("Push notification authorization error: \(error.localizedDescription)")
                return
            }

            if granted {
                Logger.viewCycle.info("Push notification permission granted, registering for remote notifications...")
                DispatchQueue.main.async {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            } else {
                Logger.viewCycle.info("Push notification permission denied by user")
            }
        }
    }

    // MARK: - APNs Token Handling

    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        let tokenString = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        Logger.viewCycle.info("APNs device token received: \(tokenString.prefix(20))...")

        // Store the device token using MainActor
        Task { @MainActor in
            DeviceService.shared.updateDeviceToken(from: deviceToken)
        }
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        // This is expected on the iOS Simulator - push notifications don't work there
        #if targetEnvironment(simulator)
        Logger.viewCycle.info("Push notifications not available on Simulator (expected)")
        #else
        Logger.viewCycle.error("Failed to register for remote notifications: \(error.localizedDescription)")
        #endif
    }
}
