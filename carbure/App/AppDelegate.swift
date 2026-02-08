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
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                Logger.viewCycle.error("Push notification authorization error: \(error.localizedDescription)")
                return
            }

            if granted {
                Logger.viewCycle.info("Push notification permission granted")
                DispatchQueue.main.async {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            } else {
                Logger.viewCycle.info("Push notification permission denied")
            }
        }
    }

    // MARK: - APNs Token Handling

    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        // Store the device token
        DeviceService.shared.updateDeviceToken(from: deviceToken)
        Logger.viewCycle.info("APNs device token received: \(DeviceService.shared.deviceToken ?? "nil")")
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        Logger.viewCycle.error("Failed to register for remote notifications: \(error.localizedDescription)")
    }
}
