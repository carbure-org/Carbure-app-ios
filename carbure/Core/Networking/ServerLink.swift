//
//  ServerLink.swift
//  carbure
//
//  Created by Ludovic Toinel on October 2026.
//

import Foundation

/// A link opening the app on a given Carbure server, typically scanned from a QR code:
/// `https://carbure.org/app/?server=https%3A%2F%2Fcarbure.example.com%2Fapi%2F&user=bob`.
///
/// The same format is read by the Android app; the domain publishes the association files
/// (`/.well-known/apple-app-site-association`, `/.well-known/assetlinks.json`).
struct ServerLink: Equatable {

    /// Server URL, normalized with a trailing slash like `ServerConfiguration.baseURL`.
    let serverURL: String
    /// Username to prefill, when the link carries one.
    let username: String?

    enum Format {
        static let scheme = "https"
        static let hosts: Set = ["carbure.org", "www.carbure.org"]
        static let path = "/app"
        static let serverParameter = "server"
        static let userParameter = "user"
    }

    /// The link read from `url`, or `nil` when it is not a valid server link.
    init?(url: URL) {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme?.lowercased() == Format.scheme,
              let host = components.host?.lowercased(), Format.hosts.contains(host),
              Self.trimmingTrailingSlashes(components.path) == Format.path else {
            return nil
        }
        let items = components.queryItems ?? []
        func value(_ name: String) -> String? {
            items.first { $0.name == name }?.value?.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard let server = value(Format.serverParameter), Self.isValidServerURL(server) else {
            return nil
        }
        serverURL = Self.normalized(server)
        username = value(Format.userParameter).flatMap { $0.isEmpty ? nil : $0 }
    }

    /// Whether `urlString` can be used as a server: an `http(s)` URL with a host.
    static func isValidServerURL(_ urlString: String) -> Bool {
        guard let url = URL(string: urlString),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host, !host.isEmpty else {
            return false
        }
        return true
    }

    /// `urlString` with a trailing slash, so endpoints can be appended.
    static func normalized(_ urlString: String) -> String {
        urlString.hasSuffix("/") ? urlString : urlString + "/"
    }

    private static func trimmingTrailingSlashes(_ path: String) -> String {
        var result = path
        while result.hasSuffix("/") { result.removeLast() }
        return result
    }
}
