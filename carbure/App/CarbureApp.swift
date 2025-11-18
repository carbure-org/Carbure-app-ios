//
//  carbureApp.swift
//  carbure
//
//  Created by Ludovic Toinel on 24/10/2023.
//

import SwiftUI

@main
/// Entrypoint de l'application Carbure.
///
/// - Responsibilities:
///   - Instancier et injecter les ViewModels partagés via `@EnvironmentObject`.
///   - Fournir la scène principale (`WindowGroup`) et la racine de navigation.
///
/// Notes:
/// - Les ViewModels sont créés en `@StateObject` ici pour garantir une seule instance
///   durant le cycle de vie de l'application.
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
