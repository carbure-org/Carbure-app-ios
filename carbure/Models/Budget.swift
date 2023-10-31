//
//  File.swift
//  carbure
//
//  Created by Ludovic Toinel on 30/10/2023.
//


import Foundation

struct Budget: Codable, Identifiable, Hashable{
    
    let id: String
    let name: String
    let budget: String
    let amount: String
    let consummed : String
    
}
