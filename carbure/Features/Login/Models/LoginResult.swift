//
//  LoginResult.swift
//  carbure
//
//  Created by Ludovic Toinel on 17/10/2026.
//

import Foundation

// MARK: - Login Result

/// Outcome of `POST /user/login`: the session, or the second step of a two-factor login.
enum LoginResult: Equatable {
    case session(token: String)
    case challenge(MfaChallenge)
}

// MARK: - Two-Factor Challenge

/// Challenge returned by `POST /user/login` when the server asks for a code of an
/// authenticator app (TOTP), to send with the code to `POST /user/login/mfa`.
struct MfaChallenge: Equatable {

    // MARK: - Types

    enum Kind: String {
        /// The user has an authenticator app: only the code is asked.
        case verify
        /// The user has none yet: he registers `secret` in his app, then gives a code.
        case enroll
    }

    // MARK: - Properties

    let kind: Kind
    let token: String
    /// Base32 secret to type in the authenticator app (registration only).
    let secret: String?
    /// `otpauth://` URI opening the authenticator app (registration only).
    let otpauthURL: URL?
}

// MARK: - Login Response

/// Body of `POST /user/login` and `POST /user/login/mfa`.
struct LoginResponse: Decodable {

    // MARK: - Properties

    let token: String?
    let mfa: String?
    let mfaToken: String?
    let secret: String?
    let otpauth: String?
    /// Recovery codes, given once when the authenticator was registered at login.
    let recoveryCodes: [String]?

    private enum CodingKeys: String, CodingKey {
        case token, mfa, secret, otpauth
        case mfaToken = "mfa_token"
        case recoveryCodes = "recovery_codes"
    }

    // MARK: - Computed Properties

    /// The session, or the challenge of the second factor; `nil` for an unexpected body.
    var result: LoginResult? {
        if let token, !token.isEmpty {
            return .session(token: token)
        }
        guard let mfa, let kind = MfaChallenge.Kind(rawValue: mfa), let mfaToken else {
            return nil
        }
        return .challenge(MfaChallenge(kind: kind, token: mfaToken, secret: secret, otpauthURL: otpauth.flatMap(Self.authenticatorURL)))
    }

    /// The URI only when it opens an authenticator app: the server chooses it.
    private static func authenticatorURL(_ uri: String) -> URL? {
        guard let url = URL(string: uri), url.scheme?.lowercased() == "otpauth" else { return nil }
        return url
    }
}

// MARK: - Health

/// Body of `GET /health`, read before logging in.
struct ServerHealth: Decodable {

    // MARK: - Constants

    /// Lowest version of the server the app works with: older servers refuse the login of
    /// the app (its `mfa` parameter arrived with the two-factor login of 1.5.0). Checked
    /// against real servers by `e2e/run.sh --server-ref v1.5.0`.
    static let minimumServerVersion = "1.5.0"
    /// First version of the server with the note of the budgets.
    private static let budgetNotesVersion = "1.13.0"
    /// First version of the server listing the transactions put on a parent category itself.
    private static let ownTransactionsVersion = "1.13.0"

    // MARK: - Properties

    let version: String?
    /// Lowest version of the app the server supports (`nil` for an older server).
    let minimumAppVersion: String?
    /// ISO 4217 code of the amounts of the server (`nil` for an older server: the euro).
    let currency: String?

    private enum CodingKeys: String, CodingKey {
        case version, currency
        case minimumAppVersion = "min_mobile_version"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = container.decodeLenientString(forKey: .version, default: "")
        let minimum = container.decodeLenientString(forKey: .minimumAppVersion)
        minimumAppVersion = minimum.isEmpty ? nil : minimum
        let currencyCode = container.decodeLenientString(forKey: .currency)
        currency = currencyCode.isEmpty ? nil : currencyCode
    }

    // MARK: - Public Methods

    /// Whether the server is older than `minimumServerVersion`, so the app cannot work with it.
    ///
    /// Read from `version` when it is a release number. A server run from its sources says
    /// `dev`: it is then recognized by `min_mobile_version`, answered since 1.5.0.
    var isTooOld: Bool {
        guard let releaseVersion else { return minimumAppVersion == nil }
        return Self.compare(releaseVersion, Self.minimumServerVersion) == .orderedAscending
    }

    /// Whether the server has the note of the budgets. An older one does not ignore a
    /// parameter it does not know: it refuses the request.
    var hasBudgetNotes: Bool { isAtLeast(Self.budgetNotesVersion) }

    /// Whether the server can list, with the sub-budgets, the transactions put on the parent itself.
    var hasOwnTransactions: Bool { isAtLeast(Self.ownTransactionsVersion) }

    /// A server run from its sources (`dev`, no number) is the latest; one without a version
    /// is the oldest.
    private func isAtLeast(_ minimum: String) -> Bool {
        guard let releaseVersion else { return version?.isEmpty == false }
        return Self.compare(releaseVersion, minimum) != .orderedAscending
    }

    /// The numbers of `version` ("1.13.0" of "v1.13.0-rc1"), `nil` for "dev" or no version.
    private var releaseVersion: String? {
        let trimmed = (version ?? "").drop { $0 == "v" || $0 == "V" }
        let numbers = trimmed.prefix { $0.isNumber || $0 == "." }
        return numbers.first?.isNumber == true ? String(numbers) : nil
    }

    /// Whether the server needs a newer version of the app than `appVersion`.
    func requiresUpdate(of appVersion: String) -> Bool {
        guard let minimumAppVersion else { return false }
        return Self.compare(appVersion, minimumAppVersion) == .orderedAscending
    }

    /// Numeric comparison of dotted versions ("1.10" > "1.9", "1.0" == "1").
    static func compare(_ lhs: String, _ rhs: String) -> ComparisonResult {
        let left = lhs.split(separator: ".").map { Int($0) ?? 0 }
        let right = rhs.split(separator: ".").map { Int($0) ?? 0 }
        for index in 0..<max(left.count, right.count) {
            let a = index < left.count ? left[index] : 0
            let b = index < right.count ? right[index] : 0
            if a != b { return a < b ? .orderedAscending : .orderedDescending }
        }
        return .orderedSame
    }
}

// MARK: - Test Push Result

/// Result of `POST /device/push` for one device token.
struct PushDeviceResult: Decodable {
    let success: Bool
    let status: String?
    let error: String?

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        success = (try? container.decodeIfPresent(Bool.self, forKey: .success)) ?? false
        status = try? container.decodeIfPresent(String.self, forKey: .status)
        error = try? container.decodeIfPresent(String.self, forKey: .error)
    }

    private enum CodingKeys: String, CodingKey {
        case success, status, error
    }
}
