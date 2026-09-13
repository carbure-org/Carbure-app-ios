//
//  AmountFormatter.swift
//  carbure
//
//  Created by Ludovic Toinel on September 2026.
//

import Foundation

/// Centralized money and percentage formatting.
///
/// Amounts returned by the API are euros, so the currency code is fixed, while the
/// decimal separator, spacing and symbol placement follow the user's locale:
/// hard-coding `"%.2f€"` produced `"1234.56€"` for every locale that writes
/// `"1 234,56 €"` or `"€1,234.56"`.
enum AmountFormatter {

    /// ISO 4217 code of the currency handled by the backend.
    private static let currencyCode = "EUR"

    /// Amount with two decimals, e.g. `"12,34 €"` (fr) or `"€12.34"` (en).
    static func currency(_ value: Double) -> String {
        value.formatted(.currency(code: currencyCode))
    }

    /// Amount rounded to whole units, e.g. `"500 €"`.
    static func wholeCurrency(_ value: Double) -> String {
        value.formatted(.currency(code: currencyCode).precision(.fractionLength(0)))
    }

    /// Amount carrying an explicit sign, e.g. `"+12,34 €"` / `"-12,34 €"`.
    static func signedCurrency(_ value: Double) -> String {
        value.formatted(.currency(code: currencyCode).sign(strategy: .always()))
    }

    /// Shortened amount for dense places such as chart axes, e.g. `"1,2 k€"`.
    static func compactCurrency(_ value: Double) -> String {
        value.formatted(
            .currency(code: currencyCode)
                .notation(.compactName)
                .precision(.fractionLength(0))
        )
    }

    /// Percentage from a value already expressed on a 0...100 scale, e.g. `"86 %"`.
    static func percent(_ value: Double) -> String {
        (value / 100).formatted(.percent.precision(.fractionLength(0)))
    }
}
