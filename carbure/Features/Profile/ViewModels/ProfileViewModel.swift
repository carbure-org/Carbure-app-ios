//
//  ProfileViewModel.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import Foundation

/// The sections of My profile, as the tabs of the portal.
enum ProfileSection: String, CaseIterable, Identifiable, Hashable {
    case account
    case mfa
    case notifications
    case devices

    var id: String { rawValue }
}

/// My profile: the user and the sections the server has. Two-factor authentication and the
/// notifications are hidden on a server without them; a failure of another kind keeps them.
@MainActor
final class ProfileViewModel: ObservableObject {

    @Published private(set) var mfa: MfaStatus?
    @Published private(set) var hasMfa = false
    @Published private(set) var hasNotifications = false

    private let networkService: CarbureNetworkService
    private let store: ProfileStore

    init(networkService: CarbureNetworkService = .shared, store: ProfileStore = .shared) {
        self.networkService = networkService
        self.store = store
    }

    /// The sections the server has.
    var sections: [ProfileSection] {
        ProfileSection.allCases.filter { section in
            switch section {
            case .mfa: hasMfa
            case .notifications: hasNotifications
            case .account, .devices: true
            }
        }
    }

    /// Read the profile and the sections again, when the screen shows.
    func load() async {
        let network = networkService
        async let mfaResult = Self.result { try await network.fetchMfaStatus() }
        async let notificationsResult = Self.result { try await network.fetchNotificationSettings() }
        _ = try? await store.refresh()
        switch await mfaResult {
        case .success(let status):
            mfa = status
            hasMfa = status.available
        case .failure(let error):
            mfa = nil
            hasMfa = !ProfileErrors.isMissingRoute(error)
        }
        if case .failure(let error) = await notificationsResult {
            hasNotifications = !ProfileErrors.isMissingRoute(error)
        } else {
            hasNotifications = true
        }
    }

    private nonisolated static func result<Value: Sendable>(_ body: @Sendable () async throws -> Value) async -> Result<Value, Error> {
        do {
            return .success(try await body())
        } catch {
            return .failure(error)
        }
    }
}
