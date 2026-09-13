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

    /// `UserDefaults` key holding the configured server URL.
    static let userDefaultsKey = "serverURL"

    /// The configured server URL, normalized with a trailing slash so endpoints
    /// can simply be appended.
    static var baseURL: String {
        let storedURL = UserDefaults.standard.string(forKey: userDefaultsKey)
        let url = storedURL ?? defaultBaseURL
        return url.hasSuffix("/") ? url : url + "/"
    }
}
