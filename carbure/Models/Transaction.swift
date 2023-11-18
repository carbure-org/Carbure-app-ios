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
    var category: String
    let amount: String
    let card: String
    let pointed: String
    let user: String
    
    
    /**
     * Return the real date of this transaction 
     */
    func getRealDateFormatted() -> String{

        let realDate = getRealDate()
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .long
        dateFormatter.timeStyle = .none
        dateFormatter.locale = Locale.autoupdatingCurrent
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
        if (Float(amount)! <= 0){
            return "DEBIT"
        }
        return "CREDIT"
    }
    /**
     * Return true if the transaction has been already pointed
     */
    func isPointed() -> Bool{
        return pointed == "true"
    }
    
    mutating func setCategory(categoryId:String){
        category = categoryId;
    }
}
