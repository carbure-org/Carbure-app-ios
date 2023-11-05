//
//  Account.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import Foundation
import OSLog

struct CarbureServer{
    
    static let baseUrl = "https://ludovic.toinel.com/carbure/"
    
    // Type for parsing
    typealias Transactions = [Transaction]
    typealias Categories = [Category]
    typealias Budgets = [Budget]
    
    // Categories
    static var categories: [String: Category] = [String: Category]()
    static var currentBudget: [String: Budget] = [String: Budget]()
    static var pendingTransactions : [Transaction] = Array()
    
    /**
     * Return the list of transactions
     */
    static func loadPendingTransactions() async {
        
        let url = URL(string: baseUrl+"api.php?resource=Transaction&action=getPendingTransactions")!

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            pendingTransactions =  try JSONDecoder().decode(Transactions.self, from: data)
        } catch  {
            Logger.viewCycle.error("Error Loading Transactions: \(error)")
        }

    }
    
    /**
     * Return the list of categories
     */
    static func loadCategories() async  {
        
        let url = URL(string: baseUrl+"api.php?resource=Transaction&action=getCategories")!
        var categoryArray : [Category] = Array()
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            categoryArray =  try JSONDecoder().decode(Categories.self, from: data)
        } catch  {
            Logger.viewCycle.error("Error Loading Categories : \(error)")
        }
        
        // Transform to a Map
        categories = categoryArray.reduce(into: [String: Category]()) {
            $0[$1.id] = $1
        }
    }
    
    /**
     * Get the current budget values
     */
    static func loadCurrentBudget() async {
        
        let url = URL(string: baseUrl+"api.php?resource=Transaction&action=getCurrentBudget")!
        var budgetArray : [Budget] = Array()
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            budgetArray =  try JSONDecoder().decode(Budgets.self, from: data)
        } catch  {
            Logger.viewCycle.error("Error Loading Budget : \(error)")
        }
        
        // Transform to a Map
        currentBudget = budgetArray.reduce(into: [String: Budget]()) {
            $0[$1.id] = $1
        }
    }
    
    /**
     * Return the transaction category
     */
    static func getCategory(categoryId: String) -> Category {
        
        if categories.isEmpty{
            Task {
                await loadCategories()
            }
        }
        
        return categories[categoryId]!
    }
    

    /**
     * Return the transaction category
     */
    static func getCurrentBudget() -> [Budget] {
        
        if currentBudget.isEmpty{
            Task {
                await loadCurrentBudget()
            }
        }
        
        return Array(currentBudget.values)
    }
    
    /**
     * Return the transaction category
     */
    static func getPendingTransactions(forceUpdate:Bool = false) -> [Transaction] {
        
        if pendingTransactions.isEmpty || forceUpdate{
            Task {
                await loadPendingTransactions()
            }
        }
        
        return pendingTransactions
    }
    
    
}
