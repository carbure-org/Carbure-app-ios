//
//  ServerCurrency.swift
//  carbure
//
//  Created by Ludovic Toinel on 20/12/2026.
//

import Foundation

/// Currency of the amounts of the server: its setting `currency`, an ISO 4217 code sent by
/// `GET /health`. It is only displayed, the server converts nothing: an instance keeps all
/// its amounts in one currency.
///
/// Saved between launches, so a restored session shows the right currency before the
/// server has answered.
final class ServerCurrency: @unchecked Sendable {

    // MARK: - Constants

    /// Currency of a server that does not say it (servers before its `currency` setting).
    static let defaultCode = "EUR"

    private static let storageKey = "serverCurrency"

    // MARK: - Properties

    static let shared = ServerCurrency()

    private let defaults: UserDefaults

    // MARK: - Initialization

    /// - Parameter defaults: Where the currency is saved; the tests use their own suite.
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    // MARK: - Public Methods

    /// ISO 4217 code of the amounts, `EUR` until a server has said otherwise.
    var code: String {
        Self.validCode(defaults.string(forKey: Self.storageKey)) ?? Self.defaultCode
    }

    /// Apply the currency answered by the server; one it does not send, or that is not an
    /// ISO 4217 code, means the euro.
    func update(to code: String?) {
        defaults.set(Self.validCode(code) ?? Self.defaultCode, forKey: Self.storageKey)
    }

    /// `code` when it has the shape of an ISO 4217 code (three capital letters), else `nil`.
    static func validCode(_ code: String?) -> String? {
        guard let code, code.count == 3, code.allSatisfy({ $0.isASCII && $0.isUppercase }) else { return nil }
        return code
    }
}
