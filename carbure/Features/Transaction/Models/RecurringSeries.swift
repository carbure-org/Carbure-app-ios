//
//  RecurringSeries.swift
//  carbure
//
//  Created by Ludovic Toinel on 19/12/2026.
//

import Foundation

/// A recurring series of a month (salary, rent, subscription, bill), found by the server
/// from the transactions seen about once a month at about the same day.
struct RecurringSeries: Decodable, Equatable, Sendable {

    // MARK: - Properties

    let label: String
    let category: Int
    let amount: Double
    let average: Double
    /// The amount changes from a month to the next: `average` tells more than the last one.
    let variable: Bool
    /// Usual day of the month.
    let day: Int
    /// The transactions of the series in the month; none when it is still expected.
    let ids: [Int]
    /// Not seen in the month (yet).
    let isExpected: Bool

    /// The amount to expect.
    var usualAmount: Double { variable ? average : amount }

    // MARK: - Decoding

    private enum CodingKeys: String, CodingKey {
        case label, category, amount, average, variable, day, ids, status
    }

    private static let expectedStatus = "expected"

    /// Only the transactions are required: a field missing from the answer keeps its default.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        ids = try container.decode([Int].self, forKey: .ids)
        label = try container.decodeIfPresent(String.self, forKey: .label) ?? ""
        category = try container.decodeIfPresent(Int.self, forKey: .category) ?? 0
        amount = try container.decodeIfPresent(Double.self, forKey: .amount) ?? 0
        average = try container.decodeIfPresent(Double.self, forKey: .average) ?? amount
        variable = try container.decodeIfPresent(Bool.self, forKey: .variable) ?? false
        day = try container.decodeIfPresent(Int.self, forKey: .day) ?? 1
        isExpected = try container.decodeIfPresent(String.self, forKey: .status) == Self.expectedStatus
    }
}
