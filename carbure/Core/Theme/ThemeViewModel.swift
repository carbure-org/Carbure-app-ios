//
//  ThemeViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on October 2026.
//

import OSLog
import SwiftUI
import UIKit

/// Display theme of the app: the system appearance by default, or the theme of the user
/// profile (`GET user/me`) when the user has chosen one, in the app or in the portal.
///
/// The last theme is kept on the device, so the app starts with it before the profile loads.
@MainActor
final class ThemeViewModel: ObservableObject {

    @Published private(set) var theme: AppTheme
    @Published private(set) var isSaving = false
    /// Why the last choice could not be saved on the server; it still applies on this device.
    @Published var saveError: String?

    private let networkService: CarbureNetworkService
    private let defaults: UserDefaults
    private var userId: Int?

    private enum Keys {
        static let theme = "appTheme"
    }

    private enum Strings {
        static let migrationPending = NSLocalizedString(
            "The theme is kept on this device: the server must apply its database migrations to save it.",
            comment: "Theme not saved, server migration pending"
        )
        static let saveFailed = NSLocalizedString(
            "The theme is kept on this device but could not be saved on the server.",
            comment: "Theme not saved on the server"
        )
    }

    private enum Status {
        static let conflict = 409
    }

    /// - Parameters:
    ///   - defaults: Store of the last theme.
    ///   - networkService: The shared service in the app, one answered by a stubbed server
    ///     in the tests.
    init(defaults: UserDefaults = .standard, networkService: CarbureNetworkService = .shared) {
        self.defaults = defaults
        self.networkService = networkService
        theme = defaults.string(forKey: Keys.theme).flatMap(AppTheme.init(rawValue:)) ?? .system
    }

    /// Read the theme of the user profile; a profile without theme keeps the current one.
    ///
    /// - Returns: The profile read, `nil` when it could not be loaded.
    @discardableResult
    func refresh() async -> UserProfile? {
        guard networkService.isAuthenticated else { return nil }
        do {
            let profile = try await networkService.fetchProfile()
            userId = profile.id
            if let profileTheme = profile.theme { apply(profileTheme) }
            return profile
        } catch {
            Logger.app.error("Theme of the profile not loaded: \(error.localizedDescription)")
            return nil
        }
    }

    /// Use `newTheme` now, and save it in the profile so the portal and the other devices follow.
    func select(_ newTheme: AppTheme) async {
        guard newTheme != theme else { return }
        apply(newTheme)
        saveError = nil
        guard networkService.isAuthenticated else { return }

        isSaving = true
        defer { isSaving = false }
        do {
            if userId == nil { userId = try await networkService.fetchProfile().id }
            guard let userId else { return }
            try await networkService.updateTheme(newTheme, userId: userId)
        } catch {
            Logger.app.error("Theme not saved: \(error.localizedDescription)")
            let pending = (error as? ServerError)?.statusCode == Status.conflict
            saveError = pending ? Strings.migrationPending : Strings.saveFailed
        }
    }

    /// Forget the user of the ended session; the theme stays until the next profile.
    func sessionEnded() {
        userId = nil
        saveError = nil
    }

    /// Force the theme on every window, sheets and alerts included.
    func applyToWindows() {
        let style: UIUserInterfaceStyle = switch theme {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .forEach { $0.overrideUserInterfaceStyle = style }
    }

    private func apply(_ newTheme: AppTheme) {
        theme = newTheme
        defaults.set(newTheme.rawValue, forKey: Keys.theme)
        applyToWindows()
    }
}
