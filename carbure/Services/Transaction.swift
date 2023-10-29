//
//  Transaction.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import Foundation

struct Transaction: Codable, Identifiable, Hashable{
    
    let id: String
    let date: String
    let rdate: String
    let type: String
    let label: String
    let category: String
    let amount: String
    let card: String
    let pointed: String
    let user: String
    

}
