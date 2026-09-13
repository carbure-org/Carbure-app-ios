//
//  Date.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import Foundation

extension Date {

    /// Shared formatter: building a `DateFormatter` is expensive and `monthName()`
    /// is called on every render of the month header.
    private static let monthNameFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .current
        // `yyyy`, not `YYYY`: the latter is the ISO week-numbering year, which rolls
        // over in late December and would display the following year.
        formatter.setLocalizedDateFormatFromTemplate("MMMM yyyy")
        return formatter
    }()

    /**
     * Return the localized month name and year of the date.
     */
    func monthName() -> String {
        Date.monthNameFormatter.string(from: self).capitalizedSentence
    }
}
