//
//  CarbureShortcuts.swift
//  carbure
//
//  Created by Ludovic Toinel on 19/12/2026.
//

import AppIntents

/// Siri phrases and Shortcuts tiles of the app. The phrases are a public contract
/// (people learn them): add new ones, do not rename or remove shipped ones. Their
/// translations are in AppShortcuts.xcstrings.
struct CarbureShortcuts: AppShortcutsProvider {

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenScreenIntent(screen: .budgets),
            phrases: [
                "Show my budgets in \(.applicationName)",
                "Open my \(.applicationName) budgets"
            ],
            shortTitle: "Budgets",
            systemImageName: "chart.pie"
        )
        AppShortcut(
            intent: OpenScreenIntent(screen: .unpointedTransactions),
            phrases: [
                "Show my transactions to point in \(.applicationName)",
                "What do I have to point in \(.applicationName)"
            ],
            shortTitle: "Transactions to Point",
            systemImageName: "checkmark.square"
        )
        AppShortcut(
            intent: OpenScreenIntent(screen: .transactions),
            phrases: [
                "Show my transactions in \(.applicationName)",
                "Open my \(.applicationName) transactions"
            ],
            shortTitle: "Transactions",
            systemImageName: "list.bullet"
        )
        AppShortcut(
            intent: OpenScreenIntent(screen: .insights),
            phrases: [
                "Show my insights in \(.applicationName)",
                "Show my month in \(.applicationName)"
            ],
            shortTitle: "Insights",
            systemImageName: "square.grid.3x3.fill"
        )
        AppShortcut(
            intent: OpenScreenIntent(screen: .trends),
            phrases: [
                "Show my trends in \(.applicationName)",
                "Show my spending history in \(.applicationName)"
            ],
            shortTitle: "Trends",
            systemImageName: "chart.xyaxis.line"
        )
        AppShortcut(
            intent: OpenScreenIntent(screen: .bankSync),
            phrases: [
                "Sync my bank accounts with \(.applicationName)",
                "Start a bank sync in \(.applicationName)"
            ],
            shortTitle: "Bank Sync",
            systemImageName: "arrow.triangle.2.circlepath"
        )
    }
}
