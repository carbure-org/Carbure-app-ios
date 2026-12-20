//
//  CarbureNetworkService+Profile.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import Foundation

/// Routes of the account of the signed-in user (My profile of the portal). The values go in
/// a JSON body, never in the address: passwords and codes must not reach the logs of a proxy.
extension CarbureNetworkService {

    private enum ProfileEndpoints {
        static let user = "user"
        static let notifications = "user/notifications"
        static let mfa = "user/mfa"
        static let mfaSetup = "user/mfa/setup"
        static let mfaEnable = "user/mfa/enable"
        static let recoveryCodes = "user/mfa/recovery-codes"
        static let devices = "device"
        static let browsers = "user/browser"
    }

    /// Answer of `PUT user`: the user, with `session` after a change of their own password.
    struct SavedProfile: Decodable, Sendable {
        let profile: UserProfile
        /// The new token of the session: a new password closes the other sessions.
        let token: String?

        private enum CodingKeys: String, CodingKey { case session }
        private struct Session: Decodable { let token: String? }

        init(from decoder: Decoder) throws {
            profile = try UserProfile(from: decoder)
            let container = try decoder.container(keyedBy: CodingKeys.self)
            token = (try? container.decodeIfPresent(Session.self, forKey: .session))?.token
        }
    }

    /// Save the fields of `update` in the profile of the user `id`.
    func updateProfile(id: Int, _ update: ProfileUpdate) async throws -> SavedProfile {
        let data = try await sendJSON(ProfileEndpoints.user, method: .put, parameters: ["id": id], body: update)
        return try Self.decode(data, endpoint: ProfileEndpoints.user)
    }

    /// 404 on a server without the notification preferences.
    func fetchNotificationSettings() async throws -> NotificationSettings {
        try await get(ProfileEndpoints.notifications)
    }

    func updateNotificationSettings(_ update: NotificationsUpdate) async throws -> NotificationSettings {
        let data = try await sendJSON(ProfileEndpoints.notifications, method: .put, body: update)
        return try Self.decode(data, endpoint: ProfileEndpoints.notifications)
    }

    /// 404 on a server without two-factor authentication.
    func fetchMfaStatus() async throws -> MfaStatus {
        try await get(ProfileEndpoints.mfa)
    }

    /// A new secret to add to the authenticator app.
    func setupMfa() async throws -> MfaSetup {
        let data = try await send(makeRequest(ProfileEndpoints.mfaSetup, method: .post), endpoint: ProfileEndpoints.mfaSetup)
        return try Self.decode(data, endpoint: ProfileEndpoints.mfaSetup)
    }

    /// Enable the app being set up with its first `code`; returns the recovery codes.
    func enableMfa(code: String) async throws -> [String] {
        try await recoveryCodes(ProfileEndpoints.mfaEnable, code: code)
    }

    /// New recovery codes, the former ones no longer working.
    func renewRecoveryCodes(code: String) async throws -> [String] {
        try await recoveryCodes(ProfileEndpoints.recoveryCodes, code: code)
    }

    /// Disable two-factor authentication with a code of the app or a recovery code.
    func disableMfa(code: String) async throws {
        _ = try await sendJSON(ProfileEndpoints.mfa, method: .delete, body: MfaCode(code: code))
    }

    /// The mobile apps signed in with the account.
    func fetchDevices() async throws -> [MobileDevice] {
        try await get(ProfileEndpoints.devices)
    }

    func deleteDevice(id: Int) async throws {
        try await write(ProfileEndpoints.devices, method: .delete, parameters: ["id": id])
    }

    /// The browsers signed in to the portal; 404 on a server without their list.
    func fetchBrowsers() async throws -> [WebBrowser] {
        try await get(ProfileEndpoints.browsers)
    }

    func deleteBrowser(id: Int) async throws {
        try await write(ProfileEndpoints.browsers, method: .delete, parameters: ["id": id])
    }

    private func recoveryCodes(_ endpoint: String, code: String) async throws -> [String] {
        let data = try await sendJSON(endpoint, method: .post, body: MfaCode(code: code))
        let codes: RecoveryCodes = try Self.decode(data, endpoint: endpoint)
        return codes.codes
    }
}
