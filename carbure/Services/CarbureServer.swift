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
    private static var categories: [Int: Category] = [Int: Category]()
    private static var budgets: [Int: Budget] = [Int: Budget]()
    private static var transactions : [Int: Transaction] = [Int: Transaction]()
    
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
    static func loadTransactions(date: Date = Date()) {
        
        Logger.viewCycle.info("Loading Transactions from server")
        
        // Get the date components from date
        let dateComponents = Calendar.current.dateComponents([.month, .year], from: date)
        
        let params: Parameters = [
            "month": dateComponents.month!,
            "year": dateComponents.year!
        ]
        
        // HTTP Request to the Carbure service
        AF.request(baseUrl+"transaction",
                   method: .get,
                   parameters: params,
                   encoding: URLEncoding(destination: .queryString),
                   headers: nil)
            .validate(statusCode: 200 ..< 299)
            .responseDecodable(of: Transactions.self){ response in
                switch response.result {
                    
                    case .success(let transactionArray):
                        transactions = transactionArray.reduce(into: [Int: Transaction]()) {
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
        
        // HTTP Request to the Carbure service
        AF.request(baseUrl+"category")
            .validate(statusCode: 200 ..< 299)
            .responseDecodable(of: Categories.self){ response in
                switch response.result {
                    
                    case .success(let categoryArray):
                        categories = categoryArray.reduce(into: [Int: Category]()) {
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
    static func loadBudgets(date: Date = Date()) {
        
        Logger.viewCycle.info("Loading Budgets from server")
        
        let dateComponents = Calendar.current.dateComponents([.month, .year], from: date)
        
        let params: Parameters = [
            "month": dateComponents.month!,
            "year": dateComponents.year!
        ]
        
        // HTTP Request to the Carbure service
        AF.request(baseUrl+"budget",
                   method: .get,
                   parameters: params,
                   encoding: URLEncoding(destination: .queryString),
                   headers: nil)
            .validate(statusCode: 200 ..< 299)
            .responseDecodable(of: Budgets.self){ response in
                switch response.result {
                    
                    case .success(let budgetArray):
                        budgets = budgetArray.reduce(into: [Int: Budget]()) {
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
        
        // HTTP Request to the Carbure service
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
    static func updateTransactionCategory(transaction: inout Transaction,categoryId:Int){
        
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
    static func getCategory(categoryId: Int) -> Category {
        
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
        budgetArray = budgetArray.sorted(by: { $0.progress > $1.progress} )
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
    static func getTransaction(transactionId: Int) -> Transaction {
        
        if transactions.isEmpty {
            loadTransactions()
        }
        
        return transactions[transactionId]!
    }
    
    
    
}
