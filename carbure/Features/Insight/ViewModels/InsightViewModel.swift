//
//  InsightViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 02/12/2023.
//

import Foundation
import Combine

// MARK: - Insight ViewModel

/// Insights of the month and its totals, for the insight screen.
@MainActor
final class InsightViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published private(set) var insights: [Insight] = []
    /// Income, planned budget and spending of the month, drawn by the squares chart.
    @Published private(set) var monthSummary: MonthlyTrend?
    @Published private(set) var isLoading = false
    /// Error of the last load.
    @Published private(set) var error: Error?

    // MARK: - Properties

    private let dataManager: CarbureDataManager
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Computed Properties

    /// Income of the month.
    var totalCredit: Double { monthSummary?.credit ?? 0 }

    /// Sum of the budgets of the month.
    var totalPlannedBudget: Double { monthSummary?.plannedBudget ?? 0 }

    /// Spending of the month.
    var totalDebit: Double { monthSummary?.debit ?? 0 }

    var hasInsights: Bool { !insights.isEmpty }

    // MARK: - Initialization

    /// - Parameter dataManager: The shared data in the app, another one in the tests.
    init(dataManager: CarbureDataManager = .shared) {
        self.dataManager = dataManager
        dataManager.$insights
            .sink { [weak self] in self?.insights = $0 }
            .store(in: &cancellables)
        dataManager.$monthSummary
            .sink { [weak self] in self?.monthSummary = $0 }
            .store(in: &cancellables)
    }

    // MARK: - Loading

    func loadInsights(for date: Date) async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await dataManager.loadInsights(for: date)
            error = nil
        } catch where !error.isCancellation {
            self.error = error
        } catch {}
    }
}
