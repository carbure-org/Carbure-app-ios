//
//  AppScreen.swift
//  carbure
//
//  Created by Ludovic Toinel on 19/12/2026.
//

import AppIntents

/// Screens a Siri shortcut can open.
///
/// The raw values are stored in the shortcuts people save: never rename or remove one,
/// only append new cases (with their display representation).
enum AppScreen: String, AppEnum {
    case transactions = "transactions"
    case unpointedTransactions = "unpointedTransactions"
    case budgets = "budgets"
    case insights = "insights"
    case trends = "trends"
    case bankSync = "bankSync"

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Screen")

    static let caseDisplayRepresentations: [AppScreen: DisplayRepresentation] = [
        .transactions: DisplayRepresentation(title: "Transactions", image: .init(systemName: "list.bullet")),
        .unpointedTransactions: DisplayRepresentation(title: "Transactions to Point", image: .init(systemName: "checkmark.square")),
        .budgets: DisplayRepresentation(title: "Budgets", image: .init(systemName: "chart.pie")),
        .insights: DisplayRepresentation(title: "Insights", image: .init(systemName: "square.grid.3x3.fill")),
        .trends: DisplayRepresentation(title: "Trends", image: .init(systemName: "chart.xyaxis.line")),
        .bankSync: DisplayRepresentation(title: "Bank Sync", image: .init(systemName: "arrow.triangle.2.circlepath"))
    ]
}
