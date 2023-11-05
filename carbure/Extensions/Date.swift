//
//  Date.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import Foundation

extension Date {
    
    /**
     * Return the month name of the date.
     */
    func monthName() -> String {
            let df = DateFormatter()
            df.setLocalizedDateFormatFromTemplate("MMMM YYYY")
            df.locale = Locale.autoupdatingCurrent
            return df.string(from: self)
    }
}
