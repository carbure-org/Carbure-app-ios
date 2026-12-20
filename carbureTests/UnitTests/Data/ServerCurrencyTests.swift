//
//  ServerCurrencyTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 20/12/2026.
//

import Foundation
import Testing
@testable import carbure

/// The currency of the server, saved for the amounts of the app.
@Suite("Server currency")
struct ServerCurrencyTests {

    // MARK: - Properties

    private let currency = ServerCurrency(defaults: UserDefaults(suiteName: "ServerCurrencyTests.\(UUID())") ?? .standard)

    // MARK: - Tests

    @Test("The euro until a server says otherwise")
    func euroByDefault() {
        #expect(currency.code == "EUR")
    }

    @Test("The currency of the server is kept")
    func update() {
        currency.update(to: "CHF")
        #expect(currency.code == "CHF")
    }

    @Test("No currency, or not an ISO 4217 code, means the euro", arguments: [nil, "", "chf", "CH", "EURO", "€"])
    func invalid(code: String?) {
        currency.update(to: "USD")
        currency.update(to: code)
        #expect(currency.code == "EUR")
    }

    @Test("Amounts carry the currency of the server")
    func formattedAmounts() {
        #expect(AmountFormatter.currency(12.5, code: "CHF").contains("CHF"))
        #expect(AmountFormatter.wholeCurrency(500, code: "USD").contains("$"))
        #expect(AmountFormatter.signedCurrency(-3, code: "GBP").contains("£"))
    }
}
