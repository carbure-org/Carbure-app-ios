//
//  ServerConfiguration.swift
//  carbure
//
//  Created by Ludovic Toinel on September 2026.
//

import Foundation

/// Single source of truth for how the app reaches its backend.
///
/// The default URL and the `UserDefaults` key used to live as literals in
/// `CarbureNetworkService`, `LoginViewModel`, `SettingView` and `BankSyncViewModel`,
/// where they could drift apart.
enum ServerConfiguration {

    /// Server URL used when the user has not configured one.
    static let defaultBaseURL = "http://192.168.2.2:3002/api/"

    /// Public demo server, opened by "Try the demo" with its shared account.
    enum Demo {
        static let baseURL = "https://demo.carbure.org/api/"
        static let username = "demo"
        static let password = "carbure"
    }

    /// `UserDefaults` key holding the configured server URL.
    static let userDefaultsKey = "serverURL"

    /// The configured server URL, normalized with a trailing slash so endpoints
    /// can simply be appended.
    static var baseURL: String {
        let storedURL = UserDefaults.standard.string(forKey: userDefaultsKey)
        return normalized(storedURL ?? defaultBaseURL)
    }

    /// Whether `urlString` can be used as a server: an `http(s)` URL with a host, and
    /// without credentials, which would hide the real host (`https://carbure.org@evil.com`).
    static func isValidServerURL(_ urlString: String) -> Bool {
        guard let components = URLComponents(string: urlString),
              let scheme = components.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = components.host, !host.isEmpty,
              components.user == nil, components.password == nil else {
            return false
        }
        return true
    }

    /// Whether `urlString` sends the passwords and the banking data in clear text.
    static func isInsecure(_ urlString: String) -> Bool {
        urlString.trimmingCharacters(in: .whitespaces).lowercased().hasPrefix("http://")
    }

    /// `urlString` with a trailing slash, so endpoints can be appended.
    static func normalized(_ urlString: String) -> String {
        urlString.hasSuffix("/") ? urlString : urlString + "/"
    }
}
