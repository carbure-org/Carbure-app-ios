//
//  Insight.swift
//  carbure
//
//  Created by Ludovic Toinel on 02/12/2023.
//

import Foundation


struct Insight: Codable, Identifiable, Hashable{
    
    let id: Int
    let name: String
    let amount : Double
    let color: String
}

