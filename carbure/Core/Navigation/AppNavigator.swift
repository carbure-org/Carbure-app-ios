//
//  AppNavigator.swift
//  carbure
//
//  Created by Ludovic Toinel on 19/12/2026.
//

import Foundation

/// Screen asked from outside the app (a Siri shortcut), shown once the session is open.
///
/// The request survives the login: a shortcut run while signed out opens the login
/// screen, and the main screen takes the request once it appears.
@MainActor
final class AppNavigator: ObservableObject {

    // MARK: - Properties

    static let shared = AppNavigator()

    /// Screen waiting to be shown by the main screen.
    @Published private(set) var pendingScreen: AppScreen?

    /// Set when the bank sync was asked to start, taken by the bank sync screen.
    private var syncRequested = false

    // MARK: - Methods

    /// Ask for `screen`; the bank sync screen also starts a synchronization.
    func open(_ screen: AppScreen) {
        syncRequested = screen == .bankSync
        pendingScreen = screen
    }

    /// The requested screen, now handled by the caller.
    func takePendingScreen() -> AppScreen? {
        defer { pendingScreen = nil }
        return pendingScreen
    }

    /// Whether a synchronization was asked; the request is then cleared.
    func takeSyncRequest() -> Bool {
        defer { syncRequested = false }
        return syncRequested
    }
}
