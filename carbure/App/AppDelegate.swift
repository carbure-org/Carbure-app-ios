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
@MainActor
class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    // MARK: - Application Lifecycle

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Set notification center delegate to handle foreground notifications
        UNUserNotificationCenter.current().delegate = self

        // Request push notification permissions
        registerForPushNotifications()
        return true
    }

    // MARK: - UNUserNotificationCenterDelegate

    /// Handle notifications when the app is in the foreground.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Show banner, play sound, and update badge even when app is in foreground
        completionHandler([.banner, .sound, .badge])
    }

    /// Handle user interaction with notifications.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        Logger.app.info("User tapped notification")

        // Handle notification tap here if needed
        completionHandler()
    }

    // MARK: - Push Notification Registration

    private func registerForPushNotifications() {
        Logger.app.info("Requesting push notification authorization...")

        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                Logger.app.error("Push notification authorization error: \(error.localizedDescription)")
                return
            }

            if granted {
                Logger.app.info("Push notification permission granted, registering for remote notifications...")
                DispatchQueue.main.async {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            } else {
                Logger.app.info("Push notification permission denied by user")
            }
        }
    }

    // MARK: - APNs Token Handling

    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Logger.app.info("APNs device token received")
        DeviceService.shared.updateDeviceToken(from: deviceToken)
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        // This is expected on the iOS Simulator - push notifications don't work there
        #if targetEnvironment(simulator)
        Logger.app.info("Push notifications not available on Simulator (expected)")
        #else
        Logger.app.error("Failed to register for remote notifications: \(error.localizedDescription)")
        #endif
    }
}
