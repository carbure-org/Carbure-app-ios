//
//  InsightViewModelTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import Foundation
import Testing
@testable import carbure

/// The insights of the month and its totals, against a stubbed server.
@MainActor
@Suite("Insight ViewModel")
struct InsightViewModelTests {

    // MARK: - Properties

    private let server = StubServer()
    private let manager: CarbureDataManager
    private let viewModel: InsightViewModel

    private typealias Path = ApiFixtures.Path

    // MARK: - Initialization

    init() {
        manager = CarbureDataManager(networkService: CarbureNetworkService(session: server.session))
        viewModel = InsightViewModel(dataManager: manager)
    }

    // MARK: - Tests

    @Test("Loading the current month gives its insights and totals")
    func loadInsights() async {
        server.on("GET", Path.insights, json: ApiFixtures.insights)
        server.on("GET", Path.trends, json: ApiFixtures.trends)

        await viewModel.loadInsights(for: Date())

        #expect(viewModel.hasInsights)
        #expect(viewModel.insights.first?.amount == -1234.5)
        // The summary is the first row of `budget/trends`
        #expect(viewModel.totalCredit == 3000)
        #expect(viewModel.totalDebit == 1800)
        #expect(viewModel.totalPlannedBudget == 2000)
        #expect(viewModel.error == nil)
    }

    @Test("A month in the future has no totals, without asking the server")
    func futureMonth() async throws {
        server.on("GET", Path.insights, json: "[]")
        let nextYear = try #require(Calendar.gregorian.date(byAdding: .year, value: 1, to: Date()))

        await viewModel.loadInsights(for: nextYear)

        #expect(viewModel.monthSummary == nil)
        #expect(viewModel.totalCredit == 0)
        #expect(server.requests(to: Path.trends).isEmpty)
    }

    @Test("A failed load is kept by the ViewModel")
    func loadError() async {
        server.on("GET", Path.insights, status: 500, json: ApiFixtures.serverFailure)
        server.on("GET", Path.trends, json: ApiFixtures.trends)

        await viewModel.loadInsights(for: Date())

        #expect(viewModel.error is ServerError)
        #expect(!viewModel.hasInsights)
    }
}

// MARK: - Insight Model Tests

@Suite("Insight model")
struct InsightModelTests {

    @Test("The sign of the amount tells income from spending")
    func sign() {
        let income = Insight(id: 1, name: "Income", amount: 150.5, color: "green")
        let spending = Insight(id: 2, name: "Spending", amount: -150.5, color: "red")
        let zero = Insight(id: 3, name: "Zero", amount: 0, color: "gray")

        #expect(income.isPositive && !income.isNegative)
        #expect(spending.isNegative && !spending.isPositive)
        #expect(!zero.isPositive)
        #expect(spending.absoluteAmount == 150.5)
    }

    @Test("An insight of the API is decoded")
    func decoding() throws {
        let json = ##"{"id":1,"name":"Test","amount":100.5,"color":"#FF0000"}"##

        let insight = try JSONDecoder().decode(Insight.self, from: Data(json.utf8))

        #expect(insight == Insight(id: 1, name: "Test", amount: 100.5, color: "#FF0000"))
    }
}
