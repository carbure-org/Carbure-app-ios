//
//  InsightView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI

/// The insights of the server, then the month drawn as squares (`budget/trends`):
/// - the squares together stand for the income (green),
/// - the first ones are blue up to the planned budget,
/// - and red up to the spending.
struct InsightView: View {
    // MARK: - Environment

    @EnvironmentObject private var insightViewModel: InsightViewModel

    // MARK: - Constants

    private enum Layout {
        static let squaresPerRow: Int = 10
        static let squareSpacing: CGFloat = 4
        static let squareCornerRadius: CGFloat = 6
        static let squareBaseOpacity: Double = 0.7
        static let squareTrailingOpacity: Double = 0.5
        static let squareShadowRadius: CGFloat = 2
        static let squareShadowOpacity: Double = 0.3
        static let squareShadowOffset: CGFloat = 1
        static let sectionSpacing: CGFloat = 16
        static let boxSpacing: CGFloat = 8
        static let legendSpacing: CGFloat = 4
        static let stateSpacing: CGFloat = 16
        static let stateTopPadding: CGFloat = 100
        static let emptyIconSize: CGFloat = 60
        /// Narrowest insight tile: two per row on iPhone, more on iPad.
        static let boxMinimumWidth: CGFloat = 150
        /// Readable width on iPad: keeps the ten squares of a row a sensible size
        /// rather than growing them with the screen.
        static let contentMaxWidth: CGFloat = 700
    }

    private enum Chart {
        /// Amount represented by one square before any scaling.
        static let baseAmountPerSquare: Double = 100
        /// Above this many squares the scale is raised, so a large income cannot
        /// make the grid render thousands of views.
        static let maxSquares: Double = 300
        /// Factor applied to the scale each time `maxSquares` is exceeded.
        static let scaleStep: Double = 10
    }

    private enum Strings {
        static let noData = NSLocalizedString("No data available", comment: "No data message")
        static let loading = NSLocalizedString("Loading insights...", comment: "Loading message")
        static func legend(_ amount: String) -> String {
            String(format: NSLocalizedString("1 square = %@", comment: "Credit chart legend"), amount)
        }
        static let chartLabel = NSLocalizedString("Credit breakdown chart", comment: "Credit chart accessibility label")
        static func chartValue(_ debit: String, _ budget: String, _ credit: String) -> String {
            String(
                format: NSLocalizedString("%@ spent, %@ planned, %@ earned", comment: "Credit chart accessibility value"),
                debit, budget, credit
            )
        }
    }

    // MARK: - Computed Properties

    /// Amount represented by one square, raised in steps so the grid stays bounded.
    private var amountPerSquare: Double {
        var scale = Chart.baseAmountPerSquare
        while insightViewModel.totalCredit / scale > Chart.maxSquares {
            scale *= Chart.scaleStep
        }
        return scale
    }

    /// Squares of the income: all of them.
    private var creditSquareCount: Int {
        squareCount(for: insightViewModel.totalCredit)
    }

    /// Squares of the planned budget, within the income.
    private var plannedSquareCount: Int {
        squareCount(for: min(insightViewModel.totalPlannedBudget, insightViewModel.totalCredit))
    }

    /// Squares of the spending, within the income.
    private var debitSquareCount: Int {
        squareCount(for: min(insightViewModel.totalDebit, insightViewModel.totalCredit))
    }

    private func squareCount(for amount: Double) -> Int {
        Int(ceil(amount / amountPerSquare))
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            content
                .frame(maxWidth: Layout.contentMaxWidth)
                .padding()
                .frame(maxWidth: .infinity)
        }
        // No `.task`: it reloaded the current month and discarded the month selected
        // in `MainView`, which owns the date and reloads when it changes.
    }

    // MARK: - View Components

    private var content: some View {
        VStack(spacing: Layout.sectionSpacing) {
            if insightViewModel.hasInsights {
                insightBoxesSection
                // Without income there is nothing to divide into squares
                if creditSquareCount > 0 {
                    creditVisualization
                }
            } else if insightViewModel.isLoading {
                loadingView
            } else {
                emptyStateView
            }
        }
    }

    // MARK: - Insight Boxes Section

    private var insightBoxesSection: some View {
        LazyVGrid(columns: [
            GridItem(.adaptive(minimum: Layout.boxMinimumWidth), spacing: Layout.boxSpacing)
        ], spacing: Layout.boxSpacing) {
            ForEach(insightViewModel.insights) { insight in
                InsightBoxView(insight: insight)
            }
        }
    }

    // MARK: - Credit Visualization

    /// Flexible columns with square cells: the grid sizes itself, which removes the
    /// hand-computed chart height that re-derived the screen width on its own.
    private var creditVisualization: some View {
        VStack(spacing: Layout.legendSpacing) {
            LazyVGrid(
                columns: Array(
                    repeating: GridItem(.flexible(), spacing: Layout.squareSpacing),
                    count: Layout.squaresPerRow
                ),
                spacing: Layout.squareSpacing
            ) {
                ForEach(0..<creditSquareCount, id: \.self) { index in
                    squareView(at: index)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Strings.chartLabel)
            .accessibilityValue(
                Strings.chartValue(
                    AmountFormatter.wholeCurrency(insightViewModel.totalDebit),
                    AmountFormatter.wholeCurrency(insightViewModel.totalPlannedBudget),
                    AmountFormatter.wholeCurrency(insightViewModel.totalCredit)
                )
            )

            Text(Strings.legend(AmountFormatter.wholeCurrency(amountPerSquare)))
                .font(Typography.detail)
                .foregroundColor(.secondary)
        }
    }

    private func squareView(at index: Int) -> some View {
        let baseColor: Color = {
            if index < debitSquareCount {
                return .red
            } else if index < plannedSquareCount {
                return .blue
            } else {
                return .green
            }
        }()

        return GlassPanel(
            cornerRadius: Layout.squareCornerRadius,
            tint: baseColor,
            baseOpacity: Layout.squareBaseOpacity,
            trailingBaseOpacity: Layout.squareTrailingOpacity
        )
        .aspectRatio(1, contentMode: .fit)
        .shadow(
            color: baseColor.opacity(Layout.squareShadowOpacity),
            radius: Layout.squareShadowRadius,
            x: 0,
            y: Layout.squareShadowOffset
        )
    }

    // MARK: - Empty & Loading States

    private var loadingView: some View {
        VStack(spacing: Layout.stateSpacing) {
            ProgressView()
            Text(Strings.loading)
                .font(Typography.label)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, Layout.stateTopPadding)
    }

    private var emptyStateView: some View {
        VStack(spacing: Layout.stateSpacing) {
            Image(systemName: "chart.pie")
                .font(.system(size: Layout.emptyIconSize))
                .foregroundColor(.secondary)
            Text(Strings.noData)
                .font(Typography.headline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Layout.stateTopPadding)
    }
}

// MARK: - Insight Box View

struct InsightBoxView: View {
    // MARK: - Properties

    let insight: Insight

    // MARK: - Constants

    private enum Layout {
        static let contentSpacing: CGFloat = 4
        static let iconSpacing: CGFloat = 6
        static let padding: CGFloat = 12
        static let cornerRadius: CGFloat = 10
        static let baseOpacity: Double = 0.25
        static let trailingBaseOpacity: Double = 0.15
        static let shadowOpacity: Double = 0.2
        static let shadowRadius: CGFloat = 4
        static let shadowOffset: CGFloat = 2
        static let nameMinimumScale: CGFloat = 0.8
    }

    // MARK: - Computed Properties

    private var insightColor: Color {
        Color(uiColor: UIColor.getCustomColor(color: insight.color))
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: Layout.contentSpacing) {
            nameRow
            amountText
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.padding)
        .background(panel)
        .shadow(color: insightColor.opacity(Layout.shadowOpacity), radius: Layout.shadowRadius, x: 0, y: Layout.shadowOffset)
        .accessibilityElement(children: .combine)
    }

    // MARK: - View Components

    private var nameRow: some View {
        HStack(spacing: Layout.iconSpacing) {
            Image(systemName: insight.displayIcon)
                .accessibilityHidden(true)
            Text(insight.name)
                .lineLimit(1)
                .minimumScaleFactor(Layout.nameMinimumScale)
        }
        .font(Typography.insightName.bold())
        .foregroundColor(insightColor)
    }

    private var amountText: some View {
        Text(AmountFormatter.wholeCurrency(insight.amount))
            .font(Typography.insightAmount)
            .foregroundColor(.primary)
    }

    private var panel: some View {
        GlassPanel(
            cornerRadius: Layout.cornerRadius,
            tint: insightColor,
            baseOpacity: Layout.baseOpacity,
            trailingBaseOpacity: Layout.trailingBaseOpacity
        )
    }
}

// MARK: - Preview

#Preview("With Data") {
    InsightView()
        .environmentObject(InsightViewModel())
}
