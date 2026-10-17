//
//  ServerError.swift
//  carbure
//
//  Created by Ludovic Toinel on 17/10/2026.
//

import Foundation

/// HTTP error answered by the Carbure API, with the message of its JSON body
/// (`{"error": "…", "code": 401, "uid": "…"}`) when there is one.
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

    var errorDescription: String? { message }

    // MARK: - Initialization

    init(statusCode: Int, message: String? = nil) {
        self.statusCode = statusCode
        self.message = message
    }

    /// The error of a failed HTTP response, `nil` when the server did not answer.
    init?(response: HTTPURLResponse?, data: Data?) {
        guard let response, !(200..<300).contains(response.statusCode) else { return nil }
        let body = data.flatMap { try? JSONDecoder().decode(Body.self, from: $0) }
        self.init(statusCode: response.statusCode, message: body?.error)
    }

    // MARK: - Body

    private struct Body: Decodable {
        let error: String?
    }
}
