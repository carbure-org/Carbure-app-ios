//
//  FirstLaunchViewModel.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import Foundation

/// ViewModel of the first launch: the server of a new user, tested before it is saved.
@MainActor
final class FirstLaunchViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published var serverURL = "" {
        didSet { if serverURL != oldValue { serverCheck = .idle } }
    }
    /// Result of the last test of the server, reset when the URL changes.
    @Published private(set) var serverCheck: ServerCheck = .idle

    // MARK: - Properties

    private let networkService: CarbureNetworkService
    /// Time to read that the server works before the login shows.
    private let resultDisplay: Duration

    // MARK: - Computed Properties

    var canTest: Bool {
        guard ServerConfiguration.isValidServerURL(trimmedURL), serverCheck != .checking else { return false }
        if case .reachable = serverCheck { return false }
        return true
    }

    private var trimmedURL: String {
        serverURL.trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Initialization

    init(networkService: CarbureNetworkService = .shared, resultDisplay: Duration = .milliseconds(1200)) {
        self.networkService = networkService
        self.resultDisplay = resultDisplay
    }

    // MARK: - Public Methods

    /// Test the typed server.
    /// - Returns: the URL to save once the server works and its result was read; `nil` when it
    ///   does not work, or when the URL was edited meanwhile.
    func testServer() async -> String? {
        guard canTest else { return nil }
        let typedURL = serverURL
        let testedURL = trimmedURL
        serverCheck = .checking
        let result = await networkService.checkServer(testedURL)
        guard serverURL == typedURL else { return nil }
        serverCheck = result
        guard case .reachable = result else { return nil }
        try? await Task.sleep(for: resultDisplay)
        return serverURL == typedURL && !Task.isCancelled ? testedURL : nil
    }
}
