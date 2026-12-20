//
//  BudgetViewModelTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import Foundation
import SwiftUI
import Testing
@testable import carbure

/// Budgets of the month: loading, editing, formatting and colours, against a stubbed server.
@MainActor
@Suite("Budget ViewModel")
struct BudgetViewModelTests {

    // MARK: - Properties

    private let server = StubServer()
    private let manager: CarbureDataManager
    private let viewModel: BudgetViewModel

    private typealias Path = ApiFixtures.Path

    // MARK: - Initialization

    init() {
        manager = CarbureDataManager(networkService: CarbureNetworkService(session: server.session))
        viewModel = BudgetViewModel(dataManager: manager)
    }

    // MARK: - Helpers

    private func budget(amount: Double = 500, consumed: Double = 250, progress: Double = 50) -> Budget {
        Budget(id: 1, name: "Groceries", budget: amount, consummed: consumed, progress: progress)
    }

    // MARK: - Loading

    @Test("Sub-budgets are looked up with the month's budgets")
    func lookup() async {
        server.on("GET", Path.budgets, json: ApiFixtures.budgets)
        await viewModel.loadBudgets(for: Date())
        server.on("GET", Path.budgets, json: ApiFixtures.subBudgets)
        await viewModel.loadSubBudgets(for: Date(), category: 10)

        #expect(viewModel.budget(for: 10)?.budget == 500)
        #expect(viewModel.budget(for: 11)?.budget == 300)
        #expect(viewModel.budget(for: 99) == nil)
    }

    @Test("The editor offers the note once the server is known to have it", arguments: [
        ("1.12.3", false), ("", false), ("1.13.0", true), ("v1.14.2", true), ("dev", true)
    ])
    func notes(version: String, expected: Bool) async {
        #expect(!viewModel.hasNotes)
        server.on("GET", Path.categories, json: ApiFixtures.categories)
        server.on("GET", Path.health, json: #"{"version": "\#(version)"}"#)

        await CategoryViewModel(dataManager: manager).loadCategories()

        #expect(viewModel.hasNotes == expected)
    }

    @Test("The transactions put on a parent itself are listed with its sub-budgets")
    func ownTransactions() async throws {
        server.on("GET", Path.categories, json: ApiFixtures.categories)
        server.on("GET", Path.budgets, json: ApiFixtures.budgets)
        await CategoryViewModel(dataManager: manager).loadCategories()
        await viewModel.loadBudgets(for: Date())
        server.on("GET", Path.budgets, json: #"""
        [{"id":10,"name":"Courses","budget":0,"consummed":12,"progress":0,"own":true},
         {"id":11,"name":"Supermarché","budget":300,"consummed":200,"progress":66}]
        """#)
        await viewModel.loadSubBudgets(for: Date(), category: 10)

        let listed = viewModel.sortedSubBudgets(of: 10)
        #expect(listed.map(\.id) == [11, 10])
        let own = try #require(listed.last)
        #expect(own.isOwn)
        #expect(viewModel.current(own)?.consummed == 12)
        #expect(viewModel.budget(for: 10)?.budget == 500, "The budget of the parent")
        let name = BudgetViewModel.displayedName(of: own, category: manager.category(for: 10))
        #expect(name != manager.category(for: 10).name)

        // Nothing spent on the parent itself in another month
        server.on("GET", Path.budgets, json: ApiFixtures.subBudgets)
        await viewModel.loadSubBudgets(for: Date(), category: 10)
        #expect(viewModel.current(own)?.consummed == 0)
    }

    @Test("The copy is offered for the month it was checked for")
    func copyPreviousMonth() async throws {
        server.on("GET", Path.budgets, json: #"[{"id":10,"name":"Courses","budget":0,"consummed":0,"progress":0}]"#)
        server.on("GET", Path.budgetCopy, json: #"{"copyable":true}"#)
        let date = Date()
        await viewModel.loadBudgets(for: date)

        #expect(viewModel.canCopyPreviousMonth(to: date))
        #expect(!viewModel.canCopyPreviousMonth(to: date.previousMonth))

        server.on("POST", Path.budgetCopy, status: 500, json: ApiFixtures.serverFailure)
        await #expect(throws: ServerError.self) {
            try await viewModel.copyPreviousMonth(to: date, overwrite: false)
        }
    }

    @Test("The refresh loads the last sub-budgets again, and none before")
    func reloadSubBudgets() async {
        server.on("GET", Path.budgets, json: ApiFixtures.subBudgets)
        await viewModel.reloadSubBudgets()
        #expect(server.requests(to: Path.budgets).isEmpty)

        await viewModel.loadSubBudgets(for: Date(), category: 10)
        await viewModel.reloadSubBudgets()

        #expect(server.requests(to: Path.budgets).map { $0.query["category"] } == ["10", "10"])
    }

    @Test("A refused budget is thrown to the editor, which then stays open")
    func createRefused() async {
        server.on("POST", Path.budgets, status: 500, json: ApiFixtures.serverFailure)

        await #expect(throws: ServerError.self) {
            try await viewModel.createBudget(categoryId: 10, amount: 600, date: Date())
        }
    }

    // MARK: - Formatting

    @Test("Amounts and progress are formatted for the locale")
    func formatting() {
        let sample = budget(amount: 500, consumed: 250.75, progress: 85.6)

        #expect(viewModel.formattedBudget(for: sample) == 500.0.formatted(.currency(code: "EUR")))
        #expect(viewModel.formattedConsumed(for: sample) == (-250.75).formatted(.currency(code: "EUR")))
        #expect(viewModel.formattedProgress(for: sample) == 0.856.formatted(.percent.precision(.fractionLength(0))))
    }

    // MARK: - Colours

    @Test("Green within the budget, orange up to 5 % over, red beyond")
    func progressColor() {
        func color(_ consumed: Double) -> Color {
            BudgetViewModel.progressColor(for: budget(consumed: consumed), categoryColor: .purple)
        }

        #expect(color(500) == .green)
        #expect(color(525) == .orange)
        #expect(color(526) == .red)
    }

    @Test("The texts take the readable shade of the same colour")
    func amountColor() {
        func color(_ consumed: Double) -> Color {
            BudgetViewModel.amountColor(for: budget(consumed: consumed), categoryColor: .purple)
        }

        #expect(color(500) == Color(uiColor: .readableGreen))
        #expect(color(525) == Color(uiColor: .readableOrange))
        #expect(color(526) == Color(uiColor: .readableRed))
    }

    @Test("Without a budget, spending is never judged")
    func noBudget() {
        let unbudgeted = budget(amount: 0, consumed: 120, progress: 0)

        #expect(BudgetViewModel.progressColor(for: unbudgeted, categoryColor: .purple) == .purple)
        #expect(BudgetViewModel.amountColor(for: unbudgeted, categoryColor: .purple) == .purple)
    }

    @Test("Whole amounts carry their sign unless rounded to zero")
    func signedWholeAmounts() {
        let whole = { (value: Double) in AmountFormatter.wholeCurrency(value, code: "EUR") }

        #expect(AmountFormatter.signedWholeCurrency(-350.4, code: "EUR") == whole(-350))
        #expect(AmountFormatter.signedWholeCurrency(20, code: "EUR").contains("+"))
        #expect(AmountFormatter.signedWholeCurrency(0, code: "EUR") == whole(0))
        #expect(AmountFormatter.signedWholeCurrency(-0.3, code: "EUR") == whole(0))
        #expect(AmountFormatter.signedCurrency(0, code: "EUR") == AmountFormatter.currency(0, code: "EUR"))
    }
}
