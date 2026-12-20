//
//  ProfileStore.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import Foundation

/// Profile of the signed-in user: shown in the menu, changed in My profile.
@MainActor
final class ProfileStore: ObservableObject {

    static let shared = ProfileStore()

    /// `nil` until it is read, and once the session ended.
    @Published private(set) var profile: UserProfile?

    private let networkService: CarbureNetworkService
    private let keychain: KeychainService

    /// - Parameters:
    ///   - networkService: The shared service in the app, one answered by a stubbed server in the tests.
    ///   - keychain: Store of the credentials of the biometric login.
    init(networkService: CarbureNetworkService = .shared, keychain: KeychainService = .shared) {
        self.networkService = networkService
        self.keychain = keychain
    }

    /// The profile read at the start of the session.
    func loaded(_ profile: UserProfile?) {
        self.profile = profile
    }

    /// Read the profile when it is not known yet, e.g. when the reading at the sign-in
    /// failed: the menu shows the name. Nothing without a session (demo) or on a failure.
    func loadIfNeeded() async {
        guard profile == nil, networkService.isAuthenticated else { return }
        _ = try? await refresh()
    }

    /// Read the profile again, as it may have changed in the portal.
    @discardableResult
    func refresh() async throws -> UserProfile {
        let profile = try await networkService.fetchProfile()
        self.profile = profile
        return profile
    }

    /// Save `update` in the profile. A new password closes the other sessions: the session
    /// goes on with the token the server gives, and a biometric login with the new password.
    func save(_ update: ProfileUpdate) async throws -> UserProfile {
        var id = profile?.id
        if id == nil { id = try await refresh().id }
        guard let id else { throw NetworkError.unexpectedResponse }
        let saved = try await networkService.updateProfile(id: id, update)
        if let token = saved.token { networkService.setSessionToken(token) }
        if let password = update.password, !password.isEmpty {
            keepBiometricLogin(of: saved.profile, password: password)
        }
        profile = saved.profile
        return saved.profile
    }

    /// Forget the user of the ended session.
    func sessionEnded() {
        profile = nil
    }

    /// The saved credentials of the biometric login, when they are the ones of this user,
    /// take the new password.
    private func keepBiometricLogin(of profile: UserProfile, password: String) {
        guard let credentials = keychain.getCredentials(), credentials.username == profile.username else { return }
        keychain.saveCredentials(username: credentials.username, password: password, server: credentials.server)
    }
}
