//
//  File.swift
//  carbure
//
//  Created by Ludovic Toinel on 30/10/2023.
//

import UIKit
import Foundation

/**
 * The Budget model used to show the budget in the app.
 */
struct Budget: Codable, Identifiable, Hashable{
    
    let id: Int
    let name: String
    var budget: Double
    let consummed: Double
    let progress : Double
}

