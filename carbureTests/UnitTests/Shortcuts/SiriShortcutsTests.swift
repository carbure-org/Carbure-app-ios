//
//  SiriShortcutsTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 19/12/2026.
//

import AppIntents
import Testing
@testable import carbure

/// The screens the Siri shortcuts open, and how the request reaches the main screen.
@MainActor
@Suite("Siri shortcuts")
struct SiriShortcutsTests {

    @Test("Every screen has a display name: a missing one crashes Shortcuts")
    func displayRepresentations() {
        for screen in AppScreen.allCases {
            #expect(AppScreen.caseDisplayRepresentations[screen] != nil, "\(screen)")
        }
    }

    @Test("The raw values saved in shortcuts never change")
    func rawValues() {
        #expect(AppScreen.allCases.map(\.rawValue) == [
            "transactions", "unpointedTransactions", "budgets", "insights", "trends", "bankSync"
        ])
    }

    @Test("The intent leaves its screen to the main screen, which takes it once")
    func pendingScreen() async throws {
        let navigator = AppNavigator.shared

        _ = try await OpenScreenIntent(screen: .budgets).perform()

        #expect(navigator.pendingScreen == .budgets)
        #expect(navigator.takePendingScreen() == .budgets)
        #expect(navigator.pendingScreen == nil)
        #expect(!navigator.takeSyncRequest(), "Only the bank sync screen starts a sync")
    }

    @Test("The bank sync shortcut asks for one synchronization")
    func syncRequest() {
        let navigator = AppNavigator.shared

        navigator.open(.bankSync)
        _ = navigator.takePendingScreen()

        #expect(navigator.takeSyncRequest())
        #expect(!navigator.takeSyncRequest(), "The request is taken once")
    }

    @Test("The intent opens the app, on a screen chosen in its summary")
    func intentMetadata() {
        #expect(OpenScreenIntent.supportedModes == .foreground)
        _ = OpenScreenIntent.parameterSummary
        _ = OpenScreenIntent()
    }
}
