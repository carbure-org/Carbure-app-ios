//
//  CarbureApp.swift
//  carbure
//
//  Created by Ludovic Toinel on 24/10/2023.
//  Refactored: February 2026
//

import SwiftUI

@main
/// Entry point of the Carbure application.
///
/// Responsibilities:
/// - Show login screen if user is not authenticated.
/// - Inject shared ViewModels via `@EnvironmentObject`.
/// - Provide the main scene (`WindowGroup`) and navigation root.
struct CarbureApp: App {

    // MARK: - App Delegate

    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    // MARK: - Shared ViewModels

    @StateObject private var transactionViewModel = TransactionViewModel()
    @StateObject private var budgetViewModel = BudgetViewModel()
    @StateObject private var insightViewModel = InsightViewModel()
    @StateObject private var categoryViewModel = CategoryViewModel()
    @StateObject private var loginViewModel = LoginViewModel()

    // MARK: - Body

    var body: some Scene {
        WindowGroup {
            rootView
                .environmentObject(transactionViewModel)
                .environmentObject(budgetViewModel)
                .environmentObject(insightViewModel)
                .environmentObject(categoryViewModel)
                .environmentObject(loginViewModel)
        }
    }

    // MARK: - Root View

    @ViewBuilder
    private var rootView: some View {
        if loginViewModel.isAuthenticated {
            SplashScreenView()
        } else {
            LoginView()
        }
    }
}
