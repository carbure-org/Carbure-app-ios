//
//  CarbureApp.swift
//  carbure
//
//  Created by Ludovic Toinel on 24/10/2023.
//

import SwiftUI

@main
/// Entry point of the Carbure application.
///
/// Responsibilities:
/// - Ask for the server at the first launch, then show login screen if user is not authenticated.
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
    @StateObject private var themeViewModel = ThemeViewModel()

    // MARK: - Body

    init() {
        // Registers the Siri phrases of the shortcuts with the system
        CarbureShortcuts.updateAppShortcutParameters()
    }

    var body: some Scene {
        WindowGroup {
            rootView
                .handlesServerLinks()
                .onAppear { themeViewModel.applyToWindows() }
                .task(id: loginViewModel.isAuthenticated) { await refreshTheme() }
                .environmentObject(transactionViewModel)
                .environmentObject(budgetViewModel)
                .environmentObject(insightViewModel)
                .environmentObject(categoryViewModel)
                .environmentObject(loginViewModel)
                .environmentObject(themeViewModel)
        }
    }

    /// The theme and the role of the profile apply once signed in; signed out, the
    /// session's role and data are forgotten.
    private func refreshTheme() async {
        if loginViewModel.isAuthenticated {
            if let profile = await themeViewModel.refresh() {
                UserAccess.shared.update(role: profile.role)
                ProfileStore.shared.loaded(profile)
            }
        } else {
            themeViewModel.sessionEnded()
            UserAccess.shared.sessionEnded()
            ProfileStore.shared.sessionEnded()
            CarbureDataManager.shared.reset()
        }
    }

    // MARK: - Root View

    @ViewBuilder
    private var rootView: some View {
        if loginViewModel.isAuthenticated {
            SplashScreenView()
        } else if loginViewModel.isServerConfigured {
            LoginView()
        } else {
            FirstLaunchView()
        }
    }
}
