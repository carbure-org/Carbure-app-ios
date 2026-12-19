//
//  OpenScreenIntent.swift
//  carbure
//
//  Created by Ludovic Toinel on 19/12/2026.
//

import AppIntents

/// Opens Carbure on a screen. The app comes to the foreground: when signed out, the
/// usual login (Face ID) comes first, then the screen. Opening the bank sync also
/// starts a synchronization.
struct OpenScreenIntent: AppIntent {

    static let title: LocalizedStringResource = "Open a Screen"
    static let description = IntentDescription("Opens Carbure on the chosen screen.")

    /// The app shows the screen: it always runs in the foreground.
    static var supportedModes: IntentModes { .foreground }

    @Parameter(title: "Screen")
    var screen: AppScreen

    static var parameterSummary: some ParameterSummary {
        Summary("Open \(\.$screen)")
    }

    init() {}

    init(screen: AppScreen) {
        self.screen = screen
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        AppNavigator.shared.open(screen)
        return .result()
    }
}
