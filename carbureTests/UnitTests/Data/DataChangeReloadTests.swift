//
//  DataChangeReloadTests.swift
//  carbureTests
//
//  Created by Claude Code on December 2026.
//

import Foundation
import SwiftUI
import Testing
@testable import carbure

/// Only the data changed on the server is reloaded: from the versions of every response,
/// and from `GET /changes` on a return to the foreground.
@MainActor
@Suite("Reload of the changed data")
struct DataChangeReloadTests {

    // MARK: - Properties

    private let server = StubServer()
    private let manager: CarbureDataManager

    private typealias Path = ApiFixtures.Path

    // MARK: - Constants

    private enum Fixtures {
        static let date = DateComponents(calendar: .gregorian, year: 2026, month: 3, day: 15).date ?? Date()
        static let changesPath = "changes"
        static let transactionId = 1
    }

    // MARK: - Initialization

    init() {
        manager = CarbureDataManager(
            networkService: CarbureNetworkService(session: server.session),
            currency: ServerCurrency(defaults: UserDefaults(suiteName: "DataChangeReloadTests.\(UUID())") ?? .standard),
            reloadDelay: .zero
        )
    }

    // MARK: - Helpers

    private func versions(budgets: Int = 1, transactions: Int = 1, changed: String? = nil) -> [String: String] {
        var headers = [DataChangeReport.versionsHeader: "budgets=\(budgets), categories=1, insights=1, transactions=\(transactions)"]
        headers[DataChangeReport.changedHeader] = changed
        return headers
    }

    /// The month loaded, every response at the versions `headers`.
    private func loadMonth(headers: [String: String]) async throws {
        server.on("GET", Path.budgets, json: ApiFixtures.budgets, headers: headers)
        server.on("GET", Path.transactions, json: ApiFixtures.transactions, headers: headers)
        try await manager.loadBudgets(for: Fixtures.date)
        try await manager.loadTransactions(for: Fixtures.date)
        await settle()
    }

    /// Let the reload of the data that moved run.
    private func settle() async {
        await manager.waitForPendingReload()
    }

    private func count(_ path: String) -> Int {
        server.requests(to: path).count
    }

    // MARK: - Responses

    @Test("A kind moved in any response reloads the data it shows, and only it")
    func movedKindReloadsItsData() async throws {
        try await loadMonth(headers: versions())

        server.on("GET", Path.transactions, json: ApiFixtures.transactions, headers: versions(budgets: 2))
        try await manager.loadTransactions(for: Fixtures.date)
        await settle()

        #expect(count(Path.budgets) == 2, "The budgets moved")
        #expect(count(Path.transactions) == 2, "Only the call of the test")
    }

    @Test("The same versions reload nothing")
    func sameVersions() async throws {
        try await loadMonth(headers: versions())

        try await manager.loadTransactions(for: Fixtures.date)
        await settle()

        #expect(count(Path.budgets) == 1)
        #expect(count(Path.transactions) == 2)
    }

    @Test("Data never loaded is not loaded because it moved")
    func unloadedData() async throws {
        server.on("GET", Path.budgets, json: ApiFixtures.budgets, headers: versions())
        try await manager.loadBudgets(for: Fixtures.date)
        await settle()

        server.on("GET", Path.budgets, json: ApiFixtures.budgets, headers: versions(transactions: 5))
        try await manager.loadBudgets(for: Fixtures.date)
        await settle()

        #expect(count(Path.transactions) == 0)
        #expect(count(Path.budgets) == 3, "Two calls, and the reload of the budgets, computed from the transactions")
    }

    @Test("The app's own write reloads nothing")
    func ownWrite() async throws {
        try await loadMonth(headers: versions())
        let transaction = try #require(manager.transactions.first)

        server.on("PUT", Path.pointTransaction, headers: versions(transactions: 2, changed: "transactions"))
        try await manager.pointTransaction(transaction)
        await settle()

        #expect(count(Path.transactions) == 1)
        #expect(count(Path.budgets) == 1)
    }

    @Test("A write of someone else in between the app's own is reloaded")
    func writeOfSomeoneElse() async throws {
        try await loadMonth(headers: versions())
        let transaction = try #require(manager.transactions.first)

        server.on("PUT", Path.pointTransaction, headers: versions(transactions: 3, changed: "transactions"))
        try await manager.pointTransaction(transaction)
        await settle()

        #expect(count(Path.transactions) == 2)
        #expect(count(Path.budgets) == 2)
    }

    @Test("After the session, nothing is reloaded")
    func reset() async throws {
        try await loadMonth(headers: versions())
        manager.reset()

        server.on("GET", Path.categories, json: ApiFixtures.categories, headers: versions(budgets: 9))
        try await manager.loadCategories()
        await settle()

        #expect(count(Path.budgets) == 1)
    }

    // MARK: - Foreground

    @Test("Back in the foreground, the kinds moved meanwhile are reloaded")
    func foregroundReloadsTheChanges() async throws {
        try await loadMonth(headers: versions())
        server.on("GET", Fixtures.changesPath, json: #"{"budgets":{"version":4,"updated_at":"2026-12-20 10:00:00"},"transactions":{"version":1,"updated_at":null},"future":{"version":1}}"#)

        await manager.reloadChangedData()
        await settle()

        #expect(count(Fixtures.changesPath) == 1)
        #expect(count(Path.budgets) == 2)
        #expect(count(Path.transactions) == 1)
    }

    @Test("Back in the foreground on an older server, everything is reloaded")
    func foregroundOnAnOlderServer() async throws {
        try await loadMonth(headers: [:])

        // The stub answers 404 to the route it was not given, as a server before 1.11
        await manager.reloadChangedData()

        #expect(count(Path.budgets) == 2)
        #expect(count(Path.transactions) == 2)
    }

    @Test("Back in the foreground without a network, nothing is reloaded")
    func foregroundOffline() async throws {
        try await loadMonth(headers: versions())
        server.goOffline()

        await manager.reloadChangedData()

        #expect(count(Path.budgets) == 1)
        #expect(!manager.budgets.isEmpty, "The data shown is kept")
    }

    // MARK: - Scene

    @Test("Only a return from the background checks the changes")
    func sceneActivation() async throws {
        try await loadMonth(headers: [:])
        let sut = MainViewModel(dataManager: manager)

        await sut.sceneDidChange(to: .inactive)
        await sut.sceneDidChange(to: .active)
        #expect(count(Fixtures.changesPath) == 0, "Control Center or the splash screen")

        await sut.sceneDidChange(to: .background)
        await sut.sceneDidChange(to: .inactive)
        await sut.sceneDidChange(to: .active)
        #expect(count(Fixtures.changesPath) == 1)

        await sut.sceneDidChange(to: .active)
        #expect(count(Fixtures.changesPath) == 1, "Once per return")
    }
}
