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
            df.locale = Locale(identifier: "fr_fr")
            df.setLocalizedDateFormatFromTemplate("MMMM YYYY")
            let month = df.string(from: self).capitalizedSentence
            return month
    }
}
