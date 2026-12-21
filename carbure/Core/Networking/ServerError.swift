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
    /// Numbers of the message (e.g. `min` of `password_too_short`), empty when none.
    let params: [String: Int]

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

    init(statusCode: Int, message: String? = nil, code: String? = nil, params: [String: Int] = [:]) {
        self.statusCode = statusCode
        self.message = message
        self.code = code
        self.params = params
    }

    /// The error of a failed HTTP response, `nil` when the server did not answer.
    init?(response: HTTPURLResponse?, data: Data?) {
        guard let response, !(200..<300).contains(response.statusCode) else { return nil }
        let body = data.flatMap { try? JSONDecoder().decode(Body.self, from: $0) }
        let params = data.flatMap { try? JSONDecoder().decode(ParamsBody.self, from: $0) }?.numbers ?? [:]
        self.init(statusCode: response.statusCode, message: body?.error, code: body?.errorCode, params: params)
    }

    // MARK: - Body

    /// `params` of the body, its numbers only: a value of another kind is left out.
    private struct ParamsBody: Decodable {
        let params: [String: Number]?

        var numbers: [String: Int] { (params ?? [:]).compactMapValues(\.value) }

        struct Number: Decodable {
            let value: Int?

            init(from decoder: Decoder) throws {
                let container = try decoder.singleValueContainer()
                if let integer = try? container.decode(Int.self) {
                    value = integer
                } else {
                    value = (try? container.decode(String.self)).flatMap { Int($0) }
                }
            }
        }
    }

    private struct Body: Decodable {
        let error: String?
        let errorCode: String?

        private enum CodingKeys: String, CodingKey {
            case error
            case errorCode = "error_code"
        }
    }
}
