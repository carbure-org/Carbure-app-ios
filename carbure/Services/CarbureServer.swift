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
    
    // Server API URL
    private static let baseUrl = "http://192.168.2.2:3002/"
    
    // Type for parsing
    private typealias Transactions = [Transaction]
    private typealias Categories = [Category]
    private typealias Budgets = [Budget]
    private typealias Insights = [Insight]
    
    // Categories
    private static var categories: [Int: Category] = [Int: Category]()
    private static var budgets: [Int: Budget] = [Int: Budget]()
    private static var transactions : [Int: Transaction] = [Int: Transaction]()
    private static var insights : [Int: Insight] = [Int: Insight]()

    /**
     * Return the list of transactions.
     */
    static func loadTransactions(date: Date = Date(), completion: @escaping ([Transaction]) -> Void) {
        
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
                    
                        completion(getTransactions())
                    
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
    static func loadCategories(completion: @escaping ([Category]) -> Void) {
        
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
                        completion(getCategories())
                        return
                    
                    case .failure(let error):
                        Logger.viewCycle.error("Error Loading Categories : \(error)")
                        return
                }
            }
    }
    
    /**
     * Return the list of insights
     */
    static func loadInsights(date: Date = Date(),completion: @escaping ([Insight]) -> Void) {
        
        Logger.viewCycle.info("Loading Insights from server")
        
        let dateComponents = Calendar.current.dateComponents([.month, .year], from: date)
        
        let params: Parameters = [
            "month": dateComponents.month!,
            "year": dateComponents.year!
        ]
        
        // HTTP Request to the Carbure service
        AF.request(baseUrl+"budget/insights",
                   method: .get,
                   parameters: params,
                   encoding: URLEncoding(destination: .queryString),
                   headers: nil)
            .validate(statusCode: 200 ..< 299)
            .responseDecodable(of: Insights.self){ response in
                switch response.result {
                    
                    case .success(let insightArray):
                        insights = insightArray.reduce(into: [Int: Insight]()) {
                            $0[$1.id] = $1
                        }
                        completion(getInsights())
                        return
                    
                    case .failure(let error):
                        Logger.viewCycle.error("Error Loading Insights : \(error)")
                        return
                }
            }
    }
    
    /**
     * Get the current budget values
     */
    static func loadBudgets(date: Date = Date(), completion: @escaping ([Budget]) -> Void) {
        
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
                        completion(getBudgets())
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
        
        // When we change a category, the transaction is automatically pointed
        transaction.pointed = 1;
    }
    
    /**
     * Create a budget for a category
     */
    static func createBudget(budget:Budget, date: Date = Date()){
        
        let params: Parameters = [
            "month": Calendar.current.component(.month, from: date),
            "year": Calendar.current.component(.year, from: date),
            "amount": budget.budget,
            "category": budget.id
        ]
        
        // HTTP Request to the Carbure service
        AF.request(baseUrl+"budget/",
                   method: .post,
                   parameters: params,
                   encoding: URLEncoding(destination: .queryString),
                   headers: nil)
            .validate(statusCode: 200 ..< 299)
            .responseData { response in
            switch response.result {
            case .success(let data):
                Logger.viewCycle.info("Budget created : \(data)")
                
            case .failure(let error):
                print(error)
            }
        }
    }
    
    /**
     * Return the transaction category
     */
    static func getCategory(categoryId: Int) -> Category {
        
        if (categories[categoryId] == nil){
            return Category(id: 0, name: "Unknown", parent_category: 0, type: "DEBIT", icon: "star", color: "gray")
        }
        
        return categories[categoryId]!
    }
    
    
    /**
     * Return the transaction categories
     */
    static func getCategories() -> [Category] {
        
        var categoryArray = Array(categories.values)
        categoryArray = categoryArray.sorted(by: { $0.name < $1.name} )
        categoryArray = categoryArray.sorted(by: { $0.type < $1.type} )
        return categoryArray
    }
    
    /**
     * Return the transaction category
     */
    static func getBudgets() -> [Budget] {
        
        var budgetArray = Array(budgets.values)
        budgetArray = budgetArray.sorted(by: { $0.consummed > $1.consummed} )
        budgetArray = budgetArray.sorted(by: { $0.budget > $1.budget} )
        return budgetArray
    }
    
    /**
     * Return the transaction category
     */
    static func getInsights() -> [Insight] {
        var insightArray = Array(insights.values)
        insightArray = insightArray.sorted(by: { $0.id < $1.id} )
        return insightArray
    }
    
    /**
     * Return the transaction category
     */
    static func getTransactions(forceUpdate:Bool = false) -> [Transaction] {
        
        var transactionsArray = Array(transactions.values)
        transactionsArray =  transactionsArray.sorted(by: {$0.getRealDate() > $1.getRealDate()})
        return transactionsArray
    }
    
    /**
     * Return the transaction category
     */
    static func getTransaction(transactionId: Int) -> Transaction {
        
        return transactions[transactionId]!
    }
    
}
