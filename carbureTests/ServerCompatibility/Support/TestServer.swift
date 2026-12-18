//
//  TestServer.swift
//  carbureTests
//
//  Created by Ludovic Toinel on December 2026.
//

import CryptoKit
import Foundation

/// The real Carbure server the compatibility tests run against: the server's e2e router
/// (`APP_ENV=e2e`), started by `e2e/run.sh` (see `e2e/README.md`).
///
/// Its URL comes from the `CARBURE_E2E_SERVER` environment variable of the test run
/// (`TEST_RUNNER_CARBURE_E2E_SERVER` for `xcodebuild`); without it the suite is skipped.
/// The database is recreated with the server's data set (`tests/e2e/server/seed.php`)
/// before each test.
enum TestServer {

    // MARK: - Types

    /// Users of the server's data set (password: `<username>-password`).
    enum User: String {
        /// Administrator.
        case admin
        /// Member of the household.
        case marie

        var password: String { rawValue + "-password" }
    }

    struct Failure: Error, CustomStringConvertible {
        let description: String
    }

    // MARK: - Constants

    private enum Constants {
        static let environmentKey = "CARBURE_E2E_SERVER"
        static let resetPath = "__e2e/reset"
        static let timeout: TimeInterval = 30
    }

    // MARK: - Properties

    /// Base URL of the API (`…/api/`), `nil` when no test server is configured.
    static let baseURL: String? = {
        guard let value = ProcessInfo.processInfo.environment[Constants.environmentKey],
              !value.isEmpty else { return nil }
        return value.hasSuffix("/") ? value : value + "/"
    }()

    static var isConfigured: Bool { baseURL != nil }

    // MARK: - Data Set

    /// Recreates the database with the data set.
    static func reset() async throws {
        _ = try await send("GET", Constants.resetPath)
    }

    /// Changes the role of `user` (`admin`, `member` or `viewer`), as an administrator.
    static func setRole(_ role: String, of user: User) async throws {
        let token = try await token(of: .admin)
        let users = try await send("GET", "user", token: token)
        guard let list = users as? [[String: Any]],
              let id = list.first(where: { $0["username"] as? String == user.rawValue })?["id"] else {
            throw Failure(description: "User \(user.rawValue) not found")
        }
        _ = try await send("PUT", "user", token: token, body: ["id": id, "role": role])
    }

    /// Requires the two-factor authentication of every user, as an administrator.
    static func requireMfa() async throws {
        let token = try await token(of: .admin)
        _ = try await send("PUT", "system/config", token: token, body: ["values": ["mfa_required": true]])
    }

    // MARK: - Two-Factor Codes

    /// Code of an authenticator app for `secret` (RFC 6238: SHA-1, 30 s, 6 digits).
    static func totp(secret: String, at date: Date = Date()) throws -> String {
        let key = try base32Decode(secret)
        var counter = UInt64(date.timeIntervalSince1970 / 30).bigEndian
        let message = Data(bytes: &counter, count: MemoryLayout<UInt64>.size)
        let hash = Array(HMAC<Insecure.SHA1>.authenticationCode(for: message, using: SymmetricKey(data: key)))
        let offset = Int(hash[hash.count - 1] & 0x0f)
        let value = (UInt32(hash[offset] & 0x7f) << 24) | (UInt32(hash[offset + 1]) << 16)
            | (UInt32(hash[offset + 2]) << 8) | UInt32(hash[offset + 3])
        return String(format: "%06d", value % 1_000_000)
    }

    private static func base32Decode(_ string: String) throws -> Data {
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")
        var bits = 0
        var buffer = 0
        var bytes = [UInt8]()
        for character in string.uppercased() where character != "=" && character != " " {
            guard let index = alphabet.firstIndex(of: character) else {
                throw Failure(description: "Invalid base32 secret")
            }
            buffer = (buffer << 5) | index
            bits += 5
            if bits >= 8 {
                bits -= 8
                bytes.append(UInt8((buffer >> bits) & 0xff))
            }
        }
        return Data(bytes)
    }

    // MARK: - Requests

    /// Session token of `user`, from a login without the second factor.
    private static func token(of user: User) async throws -> String {
        let session = try await send("POST", "user/login", body: ["username": user.rawValue, "password": user.password])
        guard let token = (session as? [String: Any])?["token"] as? String else {
            throw Failure(description: "No session for \(user.rawValue)")
        }
        return token
    }

    /// Sends a JSON request to the test server, outside the app's code.
    private static func send(_ method: String, _ path: String, token: String? = nil, body: [String: Any]? = nil) async throws -> Any? {
        guard let baseURL, let url = URL(string: baseURL + path) else {
            throw Failure(description: "No test server configured")
        }
        var request = URLRequest(url: url, timeoutInterval: Constants.timeout)
        request.httpMethod = method
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            throw Failure(description: "\(method) \(path): \(status) \(String(decoding: data, as: UTF8.self))")
        }
        return data.isEmpty ? nil : try JSONSerialization.jsonObject(with: data)
    }
}
