//
//  carbureApp.swift
//  carbure
//
//  Created by Ludovic Toinel on 24/10/2023.
//

import SwiftUI

@main
struct CarbureApp: App {
    // MARK: - Shared ViewModels
    @StateObject private var transactionViewModel = TransactionViewModel()
    @StateObject private var budgetViewModel = BudgetViewModel()
    @StateObject private var insightViewModel = InsightViewModel()
    @StateObject private var categoryViewModel = CategoryViewModel()

    var body: some Scene {
        WindowGroup {
            SplashScreenView()
                .environmentObject(transactionViewModel)
                .environmentObject(budgetViewModel)
                .environmentObject(insightViewModel)
                .environmentObject(categoryViewModel)
        }
    }
}
