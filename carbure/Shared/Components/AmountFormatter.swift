//
//  AmountFormatter.swift
//  carbure
//
//  Created by Ludovic Toinel on September 2026.
//

import Foundation

/// Centralized money and percentage formatting.
///
/// Amounts are in the currency of the server (`ServerCurrency`, the euro by default),
/// while the decimal separator, spacing and symbol placement follow the user's locale:
/// hard-coding `"%.2f€"` produced `"1234.56€"` for every locale that writes
/// `"1 234,56 €"` or `"€1,234.56"`.
enum AmountFormatter {

    /// Amount with two decimals, e.g. `"12,34 €"` (fr) or `"€12.34"` (en).
    static func currency(_ value: Double, code: String = ServerCurrency.shared.code) -> String {
        value.formatted(.currency(code: code))
    }

    /// Amount rounded to whole units, e.g. `"500 €"`.
    static func wholeCurrency(_ value: Double, code: String = ServerCurrency.shared.code) -> String {
        value.formatted(.currency(code: code).precision(.fractionLength(0)))
    }

    /// Amount carrying an explicit sign, none for zero, e.g. `"+12,34 €"` / `"-12,34 €"`.
    static func signedCurrency(_ value: Double, code: String = ServerCurrency.shared.code) -> String {
        value.formatted(.currency(code: code).sign(strategy: .always(showZero: false)))
    }

    /// Amount rounded to whole units with an explicit sign, none once rounded to zero,
    /// e.g. `"-350 €"`.
    static func signedWholeCurrency(_ value: Double, code: String = ServerCurrency.shared.code) -> String {
        value.formatted(.currency(code: code).precision(.fractionLength(0)).sign(strategy: .always(showZero: false)))
    }

    /// Shortened amount for dense places such as chart axes, e.g. `"1,2 k€"`.
    static func compactCurrency(_ value: Double, code: String = ServerCurrency.shared.code) -> String {
        value.formatted(
            .currency(code: code)
                .notation(.compactName)
                .precision(.fractionLength(0))
        )
    }

    /// Percentage from a value already expressed on a 0...100 scale, e.g. `"86 %"`.
    static func percent(_ value: Double) -> String {
        (value / 100).formatted(.percent.precision(.fractionLength(0)))
    }
}
