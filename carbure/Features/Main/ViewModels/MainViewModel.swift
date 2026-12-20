//
//  MainViewModel.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import SwiftUI

/// Keeps the data of the main screen up to date when the app comes back to the foreground:
/// only the data changed meanwhile on the server is reloaded, without any polling.
@MainActor
final class MainViewModel: ObservableObject {

    // MARK: - Properties

    private let dataManager: CarbureDataManager
    /// Set when the app goes to the background: an activation without it (Control Center,
    /// Face ID prompt, first activation after the splash screen) reloads nothing.
    private var wasInBackground = false

    // MARK: - Initialization

    /// - Parameter dataManager: The shared data in the app, another one in the tests.
    init(dataManager: CarbureDataManager = .shared) {
        self.dataManager = dataManager
    }

    // MARK: - Methods

    /// Follow the phase of the scene; back from the background, reload the data changed
    /// on the server (`GET /changes`), or all of it on an older server.
    func sceneDidChange(to phase: ScenePhase) async {
        switch phase {
        case .background:
            wasInBackground = true
        case .active where wasInBackground:
            wasInBackground = false
            await dataManager.reloadChangedData()
        default:
            break
        }
    }
}
