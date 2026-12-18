//
//  ServerError.swift
//  carbure
//
//  Created by Ludovic Toinel on 17/10/2026.
//

import Foundation

/// HTTP error answered by the Carbure API, with the message and the stable code of its JSON
/// body (`{"error": "…", "code": 403, "error_code": "read_only"}`) when there is one.
struct ServerError: LocalizedError, Equatable {

    // MARK: - Status Codes

    enum Status {
        static let unauthorized = 401
        static let forbidden = 403
        static let notFound = 404
        static let locked = 423
    }

    // MARK: - Properties

    let statusCode: Int
    /// Message of the server (in English), `nil` when the body is not the API's.
    let message: String?
    /// Stable code of the error (snake_case, e.g. `read_only`), `nil` on older servers.
    let code: String?

    /// Code of a write refused to a read-only member (role viewer).
    static let readOnlyCode = "read_only"

    /// The server refused a write because the account is read-only.
    var isReadOnly: Bool { statusCode == Status.forbidden && code == Self.readOnlyCode }

    /// The server's message, else the standard text of the status: never a generic
    /// "operation couldn't be completed".
    var errorDescription: String? {
        message ?? HTTPURLResponse.localizedString(forStatusCode: statusCode)
    }

    // MARK: - Initialization

    init(statusCode: Int, message: String? = nil, code: String? = nil) {
        self.statusCode = statusCode
        self.message = message
        self.code = code
    }

    /// The error of a failed HTTP response, `nil` when the server did not answer.
    init?(response: HTTPURLResponse?, data: Data?) {
        guard let response, !(200..<300).contains(response.statusCode) else { return nil }
        let body = data.flatMap { try? JSONDecoder().decode(Body.self, from: $0) }
        self.init(statusCode: response.statusCode, message: body?.error, code: body?.errorCode)
    }

    // MARK: - Body

    private struct Body: Decodable {
        let error: String?
        let errorCode: String?

        private enum CodingKeys: String, CodingKey {
            case error
            case errorCode = "error_code"
        }
    }
}
