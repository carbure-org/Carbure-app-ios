//
//  InsightView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//  Modernized: February 2026
//

import SwiftUI

/// Vue affichant les insights financiers avec visualisation CREDIT/BUDGET/DEBIT.
///
/// Visualisation :
/// - Toutes les cases représentent le CREDIT (base verte)
/// - Les premières cases sont bleues pour le BUDGET-PLANIFIE
/// - Les premières cases sont rouges pour le DEBIT consommé
struct InsightView: View {
    // MARK: - Environment

    @EnvironmentObject private var insightViewModel: InsightViewModel

    // MARK: - Constants

    private enum Layout {
        static let squaresPerRow: Int = 10
        static let squareSpacing: CGFloat = 4
        static let squareCornerRadius: CGFloat = 6
        static let euroPerSquare: Double = 100
        static let sectionSpacing: CGFloat = 16
        static let boxSpacing: CGFloat = 8
        static let boxCornerRadius: CGFloat = 10
    }

    private enum Strings {
        static let noData = NSLocalizedString("No data available", comment: "No data message")
    }

    // MARK: - Computed Properties (from Insight API only)

    /// Total CREDIT from insight named "CREDIT"
    private var totalCredit: Double {
        insightViewModel.insights.first { $0.name == "CREDIT" }?.absoluteAmount ?? 0
    }

    /// BUDGET-PLANIFIE from insight named "BUDGET-PLANIFIE"
    private var totalBudgetPlanifie: Double {
        insightViewModel.insights.first { $0.name == "BUDGET-PLANIFIE" }?.absoluteAmount ?? 0
    }

    /// Total DEBIT from insight named "DEBIT"
    private var totalDebit: Double {
        insightViewModel.insights.first { $0.name == "DEBIT" }?.absoluteAmount ?? 0
    }

    /// Number of squares for CREDIT (total)
    private var creditSquareCount: Int {
        max(1, Int(ceil(totalCredit / Layout.euroPerSquare)))
    }

    /// Number of squares for BUDGET-PLANIFIE
    private var budgetPlanifieSquareCount: Int {
        Int(ceil(min(totalBudgetPlanifie, totalCredit) / Layout.euroPerSquare))
    }

    /// Number of squares for DEBIT
    private var debitSquareCount: Int {
        Int(ceil(min(totalDebit, totalCredit) / Layout.euroPerSquare))
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(spacing: Layout.sectionSpacing) {
                if insightViewModel.hasInsights {
                    insightBoxesSection
                    creditVisualization
                } else if insightViewModel.isLoading {
                    loadingView
                } else {
                    emptyStateView
                }
            }
            .padding()
        }
        .task {
            await insightViewModel.loadInsights()
        }
    }

    // MARK: - Insight Boxes Section

    private var insightBoxesSection: some View {
        LazyVGrid(columns: [
            GridItem(.flexible(), spacing: Layout.boxSpacing),
            GridItem(.flexible(), spacing: Layout.boxSpacing)
        ], spacing: Layout.boxSpacing) {
            ForEach(insightViewModel.insights) { insight in
                InsightBoxView(insight: insight)
            }
        }
    }

    // MARK: - Credit Visualization

    private var creditVisualization: some View {
        GeometryReader { geometry in
            let availableWidth = geometry.size.width
            let squaresPerRow = Layout.squaresPerRow
            let totalSpacing = Layout.squareSpacing * CGFloat(squaresPerRow - 1)
            let dynamicSquareSize = (availableWidth - totalSpacing) / CGFloat(squaresPerRow)
            let columns = Array(
                repeating: GridItem(.fixed(dynamicSquareSize), spacing: Layout.squareSpacing),
                count: squaresPerRow
            )

            LazyVGrid(columns: columns, spacing: Layout.squareSpacing) {
                ForEach(0..<creditSquareCount, id: \.self) { index in
                    squareView(at: index, size: dynamicSquareSize)
                }
            }
        }
        .frame(height: calculateChartHeight())
    }

    @ViewBuilder
    private func squareView(at index: Int, size: CGFloat) -> some View {
        let baseColor: Color = {
            if index < debitSquareCount {
                return .red
            } else if index < budgetPlanifieSquareCount {
                return .blue
            } else {
                return .green
            }
        }()

        ZStack {
            // Base fill with gradient for depth
            RoundedRectangle(cornerRadius: Layout.squareCornerRadius)
                .fill(
                    LinearGradient(
                        colors: [
                            baseColor.opacity(0.7),
                            baseColor.opacity(0.5)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Glass highlight effect (top-left shine)
            RoundedRectangle(cornerRadius: Layout.squareCornerRadius)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.4),
                            Color.white.opacity(0.1),
                            Color.clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                )

            // Subtle inner border for glass effect
            RoundedRectangle(cornerRadius: Layout.squareCornerRadius)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.5),
                            Color.white.opacity(0.1),
                            baseColor.opacity(0.3)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        }
        .frame(width: size, height: size)
        .shadow(color: baseColor.opacity(0.3), radius: 2, x: 0, y: 1)
    }

    private func calculateChartHeight() -> CGFloat {
        let screenWidth = UIScreen.main.bounds.width - 32
        let totalSpacing = Layout.squareSpacing * CGFloat(Layout.squaresPerRow - 1)
        let dynamicSquareSize = (screenWidth - totalSpacing) / CGFloat(Layout.squaresPerRow)
        let rows = ceil(Double(creditSquareCount) / Double(Layout.squaresPerRow))
        return CGFloat(rows) * (dynamicSquareSize + Layout.squareSpacing) + 20
    }

    // MARK: - Empty & Loading States

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text(NSLocalizedString("Loading insights...", comment: "Loading message"))
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 100)
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "chart.pie")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text(Strings.noData)
                .font(.headline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 100)
    }
}

// MARK: - Insight Box View

struct InsightBoxView: View {
    let insight: Insight

    private var insightColor: Color {
        Color(uiColor: UIColor.getCustomColor(color: insight.color))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(insight.name)
                .font(.caption.bold())
                .foregroundColor(insightColor)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(formatAmount(insight.amount))
                .font(.title3.bold())
                .foregroundColor(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            ZStack {
                // Base fill with gradient for depth
                RoundedRectangle(cornerRadius: 10)
                    .fill(
                        LinearGradient(
                            colors: [
                                insightColor.opacity(0.25),
                                insightColor.opacity(0.15)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                // Glass highlight effect (top shine)
                RoundedRectangle(cornerRadius: 10)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.4),
                                Color.white.opacity(0.1),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .center
                        )
                    )

                // Subtle inner border for glass effect
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.6),
                                Color.white.opacity(0.2),
                                insightColor.opacity(0.3)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
        )
        .shadow(color: insightColor.opacity(0.2), radius: 4, x: 0, y: 2)
    }

    private func formatAmount(_ amount: Double) -> String {
        String(format: "%.0f€", amount)
    }
}

// MARK: - Preview

#Preview("With Data") {
    InsightView()
        .environmentObject(InsightViewModel())
}
