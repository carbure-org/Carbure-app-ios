//
//  RecurringSeries.swift
//  carbure
//
//  Created by Ludovic Toinel on 19/12/2026.
//

import Foundation

/// A recurring series of a month (salary, rent, subscription, bill), found by the server
/// from the transactions seen about once a month at about the same day.
///
/// Only its transactions of the month are used by the app, to badge them in the list.
struct RecurringSeries: Decodable, Sendable {

    // MARK: - Properties

    /// The transactions of the series in the month; none when it is still expected.
    let ids: [Int]
}
