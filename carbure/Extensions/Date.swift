//
//  Date.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import Foundation

extension Date {
    func monthName() -> String {
            let df = DateFormatter()
            df.setLocalizedDateFormatFromTemplate("MMMM YYYY")
            return df.string(from: self)
    }
}
