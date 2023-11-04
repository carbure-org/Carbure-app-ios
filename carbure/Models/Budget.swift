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
    let max: String
    let consummed: String
    let progress : String
    
    func getConsummed()-> Double{
        return Double(consummed)!
    }
    
    func getMax()-> Double{
        return Double(max)!
    }
    
    func getProgress()-> Double{
        return Double(progress)!
    }
}

}
