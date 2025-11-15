//
//  CarbureNetworkService.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation
import OSLog
import Alamofire

// MARK: - Network Service

/// Centralized network service for API communication
final class CarbureNetworkService: Sendable {
    
    // MARK: - Properties
    
    static let shared = CarbureNetworkService()
    
    // MARK: - Constants
    
    private enum Configuration {
        static let baseURL = "http://192.168.2.2:3002/"
        static let validStatusCodes = 200..<299
    }
    
    private enum Endpoints {
        static let transactions = "transaction"
        static let categories = "category"
        static let budgets = "budget"
        static let insights = "budget/insights"
        static let pointTransaction = "transaction/pointed"
        static let updateCategory = "transaction/category"
    }
    
    // MARK: - Type Aliases
    
    private typealias TransactionsResponse = [Transaction]
    private typealias CategoriesResponse = [Category]
    private typealias BudgetsResponse = [Budget]
    private typealias InsightsResponse = [Insight]
    
    // MARK: - Initialization
    
    private init() {}
    
    // MARK: - Public API Methods
    
    /// Fetch transactions for a given date
    func fetchTransactions(for date: Date) async throws -> [Transaction] {
        let parameters = dateParameters(from: date)
        
        Logger.viewCycle.info("Fetching transactions from server")
        
        return try await withCheckedThrowingContinuation { continuation in
            AF.request(
                Configuration.baseURL + Endpoints.transactions,
                method: .get,
                parameters: parameters,
                encoding: URLEncoding.queryString
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .responseDecodable(of: TransactionsResponse.self) { response in
                switch response.result {
                case .success(let transactions):
                    continuation.resume(returning: transactions)
                case .failure(let error):
                    Logger.viewCycle.error("Error fetching transactions: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Fetch all categories
    func fetchCategories() async throws -> [Category] {
        Logger.viewCycle.info("Fetching categories from server")
        
        return try await withCheckedThrowingContinuation { continuation in
            AF.request(
                Configuration.baseURL + Endpoints.categories,
                method: .get
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .responseDecodable(of: CategoriesResponse.self) { response in
                switch response.result {
                case .success(let categories):
                    continuation.resume(returning: categories)
                case .failure(let error):
                    Logger.viewCycle.error("Error fetching categories: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Fetch budgets for a given date
    /// - Parameters:
    ///   - date: The date to fetch budgets for
    ///   - category: Optional category ID to filter budgets
    func fetchBudgets(for date: Date, category: Int? = 0) async throws -> [Budget] {
        var parameters = dateParameters(from: date)
        
        // Add category filter if provided
        if let categoryId = category {
            parameters["category"] = categoryId
        }
        
        Logger.viewCycle.info("Fetching budgets from server\(category != nil ? " for category \(category!)" : "")")
        
        return try await withCheckedThrowingContinuation { continuation in
            AF.request(
                Configuration.baseURL + Endpoints.budgets,
                method: .get,
                parameters: parameters,
                encoding: URLEncoding.queryString
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .responseDecodable(of: BudgetsResponse.self) { response in
                switch response.result {
                case .success(let budgets):
                    continuation.resume(returning: budgets)
                case .failure(let error):
                    Logger.viewCycle.error("Error fetching budgets: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Fetch insights for a given date
    func fetchInsights(for date: Date) async throws -> [Insight] {
        let parameters = dateParameters(from: date)
        
        Logger.viewCycle.info("Fetching insights from server")
        
        return try await withCheckedThrowingContinuation { continuation in
            AF.request(
                Configuration.baseURL + Endpoints.insights,
                method: .get,
                parameters: parameters,
                encoding: URLEncoding.queryString
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .responseDecodable(of: InsightsResponse.self) { response in
                switch response.result {
                case .success(let insights):
                    continuation.resume(returning: insights)
                case .failure(let error):
                    Logger.viewCycle.error("Error fetching insights: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Point a transaction
    func pointTransaction(id: Int) async throws {
        Logger.viewCycle.info("Pointing transaction on server")
        
        let parameters: Parameters = ["id": id]
        
        return try await withCheckedThrowingContinuation { continuation in
            AF.request(
                Configuration.baseURL + Endpoints.pointTransaction,
                method: .put,
                parameters: parameters,
                encoding: URLEncoding.queryString
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .response { response in
                switch response.result {
                case .success:
                    Logger.viewCycle.info("Transaction pointed successfully")
                    continuation.resume()
                case .failure(let error):
                    Logger.viewCycle.error("Error pointing transaction: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Update transaction category
    func updateTransactionCategory(id: Int, categoryId: Int) async throws {
        Logger.viewCycle.info("Updating transaction category on server")
        
        let parameters: Parameters = [
            "id": id,
            "category": categoryId
        ]
        
        return try await withCheckedThrowingContinuation { continuation in
            AF.request(
                Configuration.baseURL + Endpoints.updateCategory,
                method: .put,
                parameters: parameters,
                encoding: URLEncoding.queryString
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .response { response in
                switch response.result {
                case .success:
                    Logger.viewCycle.info("Category updated successfully")
                    continuation.resume()
                case .failure(let error):
                    Logger.viewCycle.error("Error updating category: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Create a new budget
    func createBudget(categoryId: Int, amount: Double, date: Date) async throws {
        Logger.viewCycle.info("Creating budget on server")
        
        let dateComponents = Calendar.current.dateComponents([.month, .year], from: date)
        
        let parameters: Parameters = [
            "month": dateComponents.month!,
            "year": dateComponents.year!,
            "amount": amount,
            "category": categoryId
        ]
        
        return try await withCheckedThrowingContinuation { continuation in
            AF.request(
                Configuration.baseURL + Endpoints.budgets,
                method: .post,
                parameters: parameters,
                encoding: URLEncoding.queryString
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .response { response in
                switch response.result {
                case .success:
                    Logger.viewCycle.info("Budget created successfully")
                    continuation.resume()
                case .failure(let error):
                    Logger.viewCycle.error("Error creating budget: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func dateParameters(from date: Date) -> Parameters {
        let components = Calendar.current.dateComponents([.month, .year], from: date)
        return [
            "month": components.month!,
            "year": components.year!
        ]
    }
}
