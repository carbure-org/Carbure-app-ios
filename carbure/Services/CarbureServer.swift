//
//  Account.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import Foundation
import OSLog
import Alamofire

struct CarbureServer{
    
    static let baseUrl = "https://ludovic.toinel.com/carbure/"
    
    // Type for parsing
    private typealias Transactions = [Transaction]
    private typealias Categories = [Category]
    private typealias Budgets = [Budget]
    
    // Categories
    private static var categories: [String: Category] = [String: Category]()
    private static var budgets: [String: Budget] = [String: Budget]()
    private static var transactions : [String: Transaction] = [String: Transaction]()
    
    /**
     * Load all the resources for the session
     */
    static func loadSession(){
        loadTransactions()
        loadCategories()
        loadBudgets()
    }
    
    /**
     * Return the list of transactions
     */
    static func loadTransactions() {
        
        Logger.viewCycle.info("Loading Transactions from server")
        
        AF.request(baseUrl+"transaction")
            .responseDecodable(of: Transactions.self){ response in
                switch response.result {
                    
                    case .success(let transactionArray):
                        transactions = transactionArray.reduce(into: [String: Transaction]()) {
                            $0[$1.id] = $1
                        }
                  
                        return
                    
                    case .failure(let error):
                        Logger.viewCycle.error("Error Loading Transactions: \(error)")
                        return
                }
            }
    }
    
    /**
     * Return the list of categories
     */
    static func loadCategories() {
        
        Logger.viewCycle.info("Loading Categories from server")
        
        AF.request(baseUrl+"category")
            .responseDecodable(of: Categories.self){ response in
                switch response.result {
                    
                    case .success(let categoryArray):
                        categories = categoryArray.reduce(into: [String: Category]()) {
                            $0[$1.id] = $1
                        }
                        return
                    
                    case .failure(let error):
                        Logger.viewCycle.error("Error Loading Categories : \(error)")
                        return
                }
            }
    }
    
    /**
     * Get the current budget values
     */
    static func loadBudgets() {
        
        Logger.viewCycle.info("Loading Budgets from server")
        
        AF.request(baseUrl+"budget")
            .responseDecodable(of: Budgets.self){ response in
                switch response.result {
                    
                    case .success(let budgetArray):
                        budgets = budgetArray.reduce(into: [String: Budget]()) {
                            $0[$1.id] = $1
                        }
                        return
                        
                    case .failure(let error):
                        Logger.viewCycle.error("Error Loading Budget : \(error)")
                        return
                }
            }
    }
    
    
    /**
     * Get the current budget values
     */
    static func pointTransaction(transaction: inout Transaction){
        
        Logger.viewCycle.info("Point a transaction on the server")

        let params: Parameters = [
            "id": transaction.id
        ]
        
        AF.request(baseUrl+"transaction/pointed", 
                   method: .put,
                   parameters: params,
                   encoding: URLEncoding(destination: .queryString),
                   headers: nil)
            .validate(statusCode: 200 ..< 299)
            .responseData { response in
            switch response.result {
            case .success(let data):
                Logger.viewCycle.info("Transaction pointed : \(data)")
                
            case .failure(let error):
                print(error)
            }
        }
        
        transaction.setPointed()
    }
    
    
    /**
     * Update a transaction category
     */
    static func updateTransactionCategory(transaction: inout Transaction,categoryId:String){
        
        Logger.viewCycle.info("Change transaction category on the server")
        let params: Parameters = [
            "id": transaction.id,
            "category" :categoryId
        ]
        
        AF.request(baseUrl+"transaction/category", 
                   method: .put,
                   parameters: params,
                   encoding: URLEncoding(destination: .queryString),
                   headers: nil)
            .validate(statusCode: 200 ..< 299)
            .responseData { response in
            switch response.result {
            case .success(let data):
                Logger.viewCycle.info("Category updated : \(data)")
            case .failure(let error):
                print(error)
            }
        }
        
        transaction.setCategory(categoryId: categoryId);
    }
    
    
    /**
     * Return the transaction category
     */
    static func getCategory(categoryId: String) -> Category {
        
        if categories.isEmpty{
            loadCategories()
        }
        
        return categories[categoryId]!
    }
    
    
    /**
     * Return the transaction categories
     */
    static func getCategories() -> [Category] {
        
        if categories.isEmpty{
            loadCategories()
        }
        
        var categoryArray = Array(categories.values)
        categoryArray = categoryArray.sorted(by: { $0.name < $1.name} )
        return categoryArray
    }
    
    /**
     * Return the transaction category
     */
    static func getBudgets() -> [Budget] {
        
        if budgets.isEmpty{
            loadBudgets()
        }
        
        var budgetArray = Array(budgets.values)
        budgetArray = budgetArray.sorted(by: { $0.getProgress() > $1.getProgress()} )
        return budgetArray
    }
    
    /**
     * Return the transaction category
     */
    static func getTransactions(forceUpdate:Bool = false) -> [Transaction] {
        
        if transactions.isEmpty || forceUpdate{
            loadTransactions()
        }
        
        var transactionsArray = Array(transactions.values)
        transactionsArray =  transactionsArray.sorted(by: {$0.getRealDate() > $1.getRealDate()})
        return transactionsArray
    }
    
    /**
     * Return the transaction category
     */
    static func getTransaction(transactionId: String) -> Transaction {
        
        if transactions.isEmpty {
            loadTransactions()
        }
        
        return transactions[transactionId]!
    }
    
    
    
}
