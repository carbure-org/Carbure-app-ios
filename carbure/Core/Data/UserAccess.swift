//
//  UserAccess.swift
//  carbure
//
//  Created by Ludovic Toinel on 17/12/2026.
//

import Foundation

/// What the signed-in user may change. A read-only member (role `viewer`, server 1.14.0 and
/// later) reads the household data but cannot point, recategorise, set a budget or start a
/// bank sync: the app hides those actions. The server stays the reference: any write it
/// refuses with `403 read_only` turns the app read-only too, e.g. after a role change.
@MainActor
final class UserAccess: ObservableObject {

    static let shared = UserAccess()

    @Published private(set) var isReadOnly = false

    nonisolated static let viewerRole = "viewer"

    /// Whether `role` (`admin`, `member` or `viewer`) can only read; a server without
    /// roles sends none: full access.
    nonisolated static func isReadOnly(role: String?) -> Bool {
        role == viewerRole
    }

    /// Apply the role of the user profile.
    func update(role: String?) {
        isReadOnly = Self.isReadOnly(role: role)
    }

    /// The server refused a write because the account is read-only.
    func markReadOnly() {
        isReadOnly = true
    }

    /// Forget the role of the ended session.
    func sessionEnded() {
        isReadOnly = false
    }

    /// Turn the app read-only when `error` is a `403 read_only` refusal of the server.
    nonisolated static func report(_ error: Error) {
        guard (error as? ServerError)?.isReadOnly == true else { return }
        Task { @MainActor in shared.markReadOnly() }
    }
}
