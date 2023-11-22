//
//  Transaction.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import Foundation
import UIKit

struct Transaction: Codable, Identifiable, Hashable{
    
    let id: Int
    let date: String
    let rdate: String
    let type: Int
    let label: String
    var category: Int
    let amount: Double
    let card: String
    var pointed: Int
    
    /**
     * Return the real date of this transaction 
     */
    func getRealDateFormatted() -> String{

        let realDate = getRealDate()
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .long
        dateFormatter.timeStyle = .none
        dateFormatter.locale = Locale.current
        return dateFormatter.string(from: realDate)
    }
    
    /**
     * Return the real date.
     */
    func getRealDate()->Date{
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let realDate : Date = dateFormatter.date(from: rdate)!
        return realDate
    }
    
    /**
     * Return the type of transaction
     */
    func getType()->String{
        if (amount <= 0){
            return "DEBIT"
        }
        return "CREDIT"
    }
    /**
     * Return true if the transaction has been already pointed
     */
    func isPointed() -> Bool{
        return pointed == 1
    }
    
    /**
     * Return true if the transaction has been already pointed
     */
    mutating func setPointed() {
        pointed = 1
    }
    
    /**
     * Change the category id
     */
    mutating func setCategory(categoryId:Int){
        category = categoryId;
    }
    
    /**
     * Return the transaction color
     */
    func getColor() -> UIColor {
        if (amount < 0) {
            return UIColor.darkGray
        } else {
            return UIColor.systemGreen
        }
    }
}
