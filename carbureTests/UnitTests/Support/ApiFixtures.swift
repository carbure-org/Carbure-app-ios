//
//  ApiFixtures.swift
//  carbureTests
//
//  Created by Ludovic Toinel on December 2026.
//

import Foundation

/// Answers of the Carbure API, in the shape the server sends them.
enum ApiFixtures {

    // MARK: - Endpoints

    enum Path {
        static let login = "user/login"
        static let loginMfa = "user/login/mfa"
        static let health = "health"
        static let transactions = "transaction"
        static let recurringTransactions = "transaction/recurring"
        static let pointTransaction = "transaction/pointed"
        static let updateCategory = "transaction/category"
        static let categories = "category"
        static let budgets = "budget"
        static let budgetCopy = "budget/copy"
        static let insights = "budget/insights"
        static let trends = "budget/trends"
        static let testPush = "device/push"
    }

    // MARK: - Authentication

    /// `GET /health` of a server the app supports.
    static let health = #"{"status":"ok","version":"1.13.0","database":"ok","min_mobile_version":"1.0"}"#
    /// `GET /health` of a server older than 1.5.0, released (version) or run from its sources ("dev").
    static let oldHealth = #"{"status":"ok","version":"1.4.0","database":"ok"}"#
    static let oldDevHealth = #"{"status":"ok","version":"dev","database":"ok"}"#

    static let token = "jwt-token"
    static let session = #"{"exp":1762000000,"sub":1,"iat":1759400000,"token":"jwt-token"}"#
    static let verifyChallenge = #"{"mfa":"verify","mfa_token":"challenge-token","exp":1759400300}"#
    static let mfaSession = #"{"token":"jwt-token","recovery_codes":["abcde-fghij","klmno-pqrst"]}"#
    static let unauthorized = #"{"error":"Invalid credentials","code":401,"uid":"x"}"#
    static let serverFailure = #"{"error":"Internal error","code":500}"#

    // MARK: - Data

    /// Two transactions: an unpointed grocery expense, and a pointed salary.
    static let transactions = #"""
    [
      {"id":1,"date":"2026-12-02","rdate":"2026-12-01","type":0,"label":"CB CARREFOUR","category":11,"amount":-60.99,"card":"VISA","pointed":0},
      {"id":2,"date":"2026-12-01","rdate":"2026-12-01","type":1,"label":"VIR SALAIRE","category":20,"amount":2150,"card":null,"pointed":1}
    ]
    """#

    /// The salary, received this month, and a subscription still expected.
    static let recurringSeries = #"""
    [
      {"label":"VIR SALAIRE","category":20,"amount":2150,"average":2150,"variable":false,"day":1,"months":6,"last":"2026-12-01","ids":[2],"date":"2026-12-01","status":"received"},
      {"label":"NETFLIX","category":11,"amount":-13.49,"average":-13.49,"variable":false,"day":20,"months":6,"last":"2026-11-20","ids":[],"date":null,"status":"expected"}
    ]
    """#

    /// A root category, one of its children, and an unrelated root.
    static let categories = #"""
    [
      {"id":10,"name":"Alimentation","parent_category":null,"type":"DEBIT","icon":"cart.fill","color":"green"},
      {"id":11,"name":"Supermarché","parent_category":10,"type":"DEBIT","icon":"cart.fill","color":"green"},
      {"id":20,"name":"Salaire","parent_category":null,"type":"CREDIT","icon":"banknote","color":"blue"}
    ]
    """#

    static let budgets = #"""
    [
      {"id":10,"name":"Alimentation","budget":500,"consummed":350,"progress":70},
      {"id":20,"name":"Salaire","budget":0,"consummed":0,"progress":0}
    ]
    """#

    static let budgetsAfterCreation = #"""
    [
      {"id":10,"name":"Alimentation","budget":600,"consummed":350,"progress":58}
    ]
    """#

    static let subBudgets = #"""
    [
      {"id":11,"name":"Supermarché","budget":300,"consummed":200,"progress":66}
    ]
    """#

    static let insights = #"""
    [
      {"id":1,"name":"Dépenses","color":"red","icon":"trending_down","amount":-1234.5}
    ]
    """#

    static let trends = #"""
    [
      {"month":"2026-11","debit":1800,"credit":3000,"planned":2000},
      {"month":"2026-12","debit":1200,"credit":3000,"planned":2000}
    ]
    """#
}
