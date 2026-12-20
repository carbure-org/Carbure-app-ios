//
//  ProfileModels.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import Foundation

/// Body of `PUT user`: only the fields sent change. `currentPassword` is required to change
/// `password` or `email`.
struct ProfileUpdate: Encodable, Equatable, Sendable {
    var email: String?
    var firstname: String?
    var lastname: String?
    var language: String?
    var password: String?
    var currentPassword: String?

    private enum CodingKeys: String, CodingKey {
        case email, firstname, lastname, language, password
        case currentPassword = "current_password"
    }

    /// Whether a field of the profile changes, the current password aside.
    var changesSomething: Bool {
        [email, firstname, lastname, language, password].contains { $0 != nil }
    }
}

/// Body of `GET user/mfa`: two-factor authentication of the signed-in user.
struct MfaStatus: Decodable, Equatable, Sendable {
    /// The database migration of the server is applied.
    var available = false
    /// Enforced by the administrator.
    var required = false
    var enabled = false
    var recoveryCodesLeft = 0

    private enum CodingKeys: String, CodingKey {
        case available, required, enabled
        case recoveryCodesLeft = "recovery_codes_left"
    }

    init(available: Bool = false, required: Bool = false, enabled: Bool = false, recoveryCodesLeft: Int = 0) {
        self.available = available
        self.required = required
        self.enabled = enabled
        self.recoveryCodesLeft = recoveryCodesLeft
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        available = container.decodeLenientBool(forKey: .available) ?? false
        required = container.decodeLenientBool(forKey: .required) ?? false
        enabled = container.decodeLenientBool(forKey: .enabled) ?? false
        recoveryCodesLeft = container.decodeLenientInt(forKey: .recoveryCodesLeft) ?? 0
    }
}

/// Body of `POST user/mfa/setup`: the secret to add to the authenticator app.
struct MfaSetup: Decodable, Equatable, Sendable {
    let secret: String
    let otpauth: String?

    var otpauthURL: URL? { otpauth.flatMap(URL.init(string:)) }
}

/// Recovery codes of `POST user/mfa/enable` and `POST user/mfa/recovery-codes`, shown once.
struct RecoveryCodes: Decodable, Sendable {
    let codes: [String]

    private enum CodingKeys: String, CodingKey {
        case codes = "recovery_codes"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        codes = (try? container.decodeIfPresent([String].self, forKey: .codes)) ?? []
    }
}

/// A code of the authenticator app, or a recovery code to disable two-factor authentication.
struct MfaCode: Encodable, Sendable {
    let code: String
}

/// A device of `GET device`: a mobile app signed in with the account.
struct MobileDevice: Decodable, Identifiable, Equatable, Sendable {
    let id: Int
    var name: String?
    /// Push token; `nil` when the app sent none: no notification reaches it.
    var token: String?
    var platform: String?
    var lastLogin: String?
    var model: String?
    var osVersion: String?
    var appVersion: String?

    private enum CodingKeys: String, CodingKey {
        case id, name, token, platform, lastLogin, model
        case osVersion = "os_version"
        case appVersion = "app_version"
    }

    init(id: Int, name: String? = nil, token: String? = nil, platform: String? = nil) {
        self.id = id
        self.name = name
        self.token = token
        self.platform = platform
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decodeLenientInt(forKey: .id) ?? 0
        name = container.decodeOptionalString(forKey: .name)
        token = container.decodeOptionalString(forKey: .token).flatMap { $0.isEmpty ? nil : $0 }
        platform = container.decodeOptionalString(forKey: .platform)
        lastLogin = container.decodeOptionalString(forKey: .lastLogin)
        model = container.decodeOptionalString(forKey: .model)
        osVersion = container.decodeOptionalString(forKey: .osVersion)
        appVersion = container.decodeOptionalString(forKey: .appVersion)
    }

    /// The system and its version, e.g. "iOS 26.1".
    var system: String? {
        let system = platform.map { $0 == "ios" ? "iOS" : $0 == "android" ? "Android" : $0 }
        let text = [system, osVersion].compactMap { $0 }.joined(separator: " ")
        return text.isEmpty ? nil : text
    }
}

/// A web browser of `GET user/browser`, from which the user signed in to the portal.
struct WebBrowser: Decodable, Identifiable, Equatable, Sendable {
    let id: Int
    /// User-Agent of the browser.
    var label: String?
    var createdAt: String?
    var lastLogin: String?

    private enum CodingKeys: String, CodingKey {
        case id, label
        case createdAt = "created_at"
        case lastLogin = "last_login"
    }

    init(id: Int, label: String? = nil) {
        self.id = id
        self.label = label
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decodeLenientInt(forKey: .id) ?? 0
        label = container.decodeOptionalString(forKey: .label)
        createdAt = container.decodeOptionalString(forKey: .createdAt)
        lastLogin = container.decodeOptionalString(forKey: .lastLogin)
    }
}

/// Dates of the server (`2026-12-20 09:21:00`, or ISO 8601), shown as a medium date.
enum ServerDate {

    private static let formats = ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd'T'HH:mm:ssXXXXX", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd"]

    /// `text` as a date of the user's language, the text itself when it is not a date.
    static func display(_ text: String?) -> String? {
        guard let text, !text.isEmpty else { return nil }
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        for format in formats {
            parser.dateFormat = format
            if let date = parser.date(from: text) {
                return date.formatted(date: .abbreviated, time: .omitted)
            }
        }
        return text
    }
}
