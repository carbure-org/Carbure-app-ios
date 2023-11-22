//
//  File.swift
//  carbure
//
//  Created by Ludovic Toinel on 30/10/2023.
//

import UIKit
import Foundation

struct Budget: Codable, Identifiable, Hashable{
    
    let id: Int
    let name: String
    let max: Double
    let consummed: Double
    let progress : Double
    

}

