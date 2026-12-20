//
//  ServerCheck.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import Foundation
import OSLog

/// Result of the test of a server URL, from the first launch, the login screen or the settings.
enum ServerCheck: Equatable {
    case idle
    case checking
    /// A Carbure server the app works with.
    case reachable(version: String)
    /// The server answers but needs a newer version of the app.
    case updateRequired
    /// The server answers but is older than the app supports.
    case serverTooOld
    /// Something else than Carbure answers at this address.
    case notCarbure
    /// The identity of the server cannot be verified (expired, self-signed, other host).
    case invalidCertificate
    /// Carbure answers with an error of its own, e.g. without its database.
    case serverError
    case unreachable

    // MARK: - Initialization

    init(_ error: LoginError) {
        switch error {
        case .updateRequired: self = .updateRequired
        case .serverTooOld: self = .serverTooOld
        }
    }

    /// The result of a server that answered `health`.
    init(_ health: ServerHealth) {
        guard let version = health.version, !version.isEmpty else {
            // JSON of something else
            self = .notCarbure
            return
        }
        self = LoginError(health).map(ServerCheck.init) ?? .reachable(version: version)
    }

    /// The result of a test that failed with `error`.
    init(failure error: Error) {
        switch error {
        case let error as ServerError:
            self = error.statusCode >= Self.firstServerErrorCode ? .serverError : .notCarbure
        case is NetworkError:
            // A web page
            self = .notCarbure
        case let error as URLError where Self.certificateErrors.contains(error.code):
            self = .invalidCertificate
        default:
            self = .unreachable
        }
    }

    // MARK: - Constants

    private static let firstServerErrorCode = 500
    private static let certificateErrors: Set<URLError.Code> = [
        .secureConnectionFailed,
        .serverCertificateUntrusted,
        .serverCertificateHasBadDate,
        .serverCertificateNotYetValid,
        .serverCertificateHasUnknownRoot
    ]
}

// MARK: - Test

extension CarbureNetworkService {
    /// Asks its health to the server at `url`, without saving it, and tells whether the app
    /// works with it.
    func checkServer(_ url: String) async -> ServerCheck {
        do {
            return ServerCheck(try await fetchHealth(of: url))
        } catch {
            Logger.app.error("Server test failed: \(error.localizedDescription)")
            return ServerCheck(failure: error)
        }
    }
}
