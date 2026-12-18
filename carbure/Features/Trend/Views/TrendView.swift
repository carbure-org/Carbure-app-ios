//
//  TrendView.swift
//  carbure
//
//  Created by Ludovic Toinel on September 2026.
//

import SwiftUI

/// Month-by-month evolution of income, planned budget and spending over the last two years.
struct TrendView: View {

    // MARK: - Properties

    @StateObject private var viewModel = TrendViewModel()
    /// Month the reader is scrubbing on the chart, `nil` when they are not touching it.
    @State private var selectedMonth: Date?

    // MARK: - Constants

    private enum Layout {
        static let sectionSpacing: CGFloat = 20
        static let chartHeight: CGFloat = 280
        static let readoutRowSpacing: CGFloat = 6
        static let readoutSpacing: CGFloat = 2
        static let readoutPaddingHorizontal: CGFloat = 14
        static let readoutPaddingVertical: CGFloat = 8
        static let readoutCornerRadius: CGFloat = 10
        static let legendSpacing: CGFloat = 10
        static let legendDotSize: CGFloat = 10
        static let legendItemSpacing: CGFloat = 6
        static let legendInactiveOpacity: Double = 0.35
        static let summarySpacing: CGFloat = 12
        static let summaryColumnSpacing: CGFloat = 12
        static let cardSpacing: CGFloat = 4
        static let cardPadding: CGFloat = 12
        static let cardCornerRadius: CGFloat = 12
        static let cardBaseOpacity: Double = 0.2
        static let cardTrailingOpacity: Double = 0.12
        static let stateSpacing: CGFloat = 16
        static let stateIconSize: CGFloat = 50
        static let statePadding: CGFloat = 40
        /// Share of a month's slot filled by its bars, the rest being the gap between months.
        static let monthSlotFill: Double = 0.8
        /// Where the balance swatch switches from the gain to the loss colour.
        static let swatchSplitLocation: CGFloat = 0.5
        static let summaryTitleMinimumScale: CGFloat = 0.8
    }

    private enum Strings {
        static let title = NSLocalizedString("Trend", comment: "Trend screen title")
        static func subtitle(_ months: Int) -> String {
            String(format: NSLocalizedString("Last %d months", comment: "Trend period subtitle"), months)
        }
        static let saved = NSLocalizedString("Set aside", comment: "Centre readout label, positive balance")
        static let overspent = NSLocalizedString("Overspent", comment: "Centre readout label, negative balance")
        static let loading = NSLocalizedString("Loading your history...", comment: "Trend loading message")
        static let loadFailed = NSLocalizedString("Unable to load your history", comment: "Trend failure message")
        static let retry = NSLocalizedString("Retry", comment: "Retry button")
        static let retryHint = NSLocalizedString("Tries loading your data again", comment: "Retry button accessibility hint")
        static let refreshHint = NSLocalizedString("Reloads your history", comment: "Trend refresh button accessibility hint")
        static let legendHint = NSLocalizedString("Shows or hides this series on the chart", comment: "Trend legend item accessibility hint")
        static let noData = NSLocalizedString("No data available", comment: "No data message")
        static let refresh = NSLocalizedString("Refresh", comment: "Refresh button")
        static let averageSpending = NSLocalizedString("Average spending", comment: "Trend summary card")
        static let averageIncome = NSLocalizedString("Average income", comment: "Trend summary card")
        static let totalBalance = NSLocalizedString("Cumulated balance", comment: "Trend summary card")
        static let overBudget = NSLocalizedString("Months over budget", comment: "Trend summary card")
        static let highestMonth = NSLocalizedString("Highest month", comment: "Trend summary card")
        static let lowestMonth = NSLocalizedString("Lowest month", comment: "Trend summary card")
        static func overBudgetValue(_ count: Int, _ total: Int) -> String {
            String(format: NSLocalizedString("%d of %d", comment: "Count out of total"), count, total)
        }
        static func spendingUp(_ amount: String) -> String {
            String(format: NSLocalizedString("Spending up by %@ per month", comment: "Trend drift"), amount)
        }
        static func spendingDown(_ amount: String) -> String {
            String(format: NSLocalizedString("Spending down by %@ per month", comment: "Trend drift"), amount)
        }
        static let spendingStable = NSLocalizedString("Spending is stable", comment: "Trend drift")
        static func chartValue(_ month: String, _ series: String, _ amount: String) -> String {
            String(format: NSLocalizedString("%@, %@: %@", comment: "Chart point accessibility value"), month, series, amount)
        }
    }

    // MARK: - Computed Properties

    /// Month whose balance is shown above the chart: the one being scrubbed, else the latest.
    private var focusedTrend: MonthlyTrend? {
        guard let selectedMonth else { return viewModel.latestTrend }
        return viewModel.trend(nearest: selectedMonth)
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            content
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(Strings.title)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { refreshButton }
        }
        .task { await viewModel.loadIfNeeded() }
    }

    // MARK: - View Components

    private var content: some View {
        VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
            if viewModel.isLoading && !viewModel.hasData {
                loadingView
            } else if viewModel.error != nil && !viewModel.hasData {
                failureView
            } else if viewModel.hasData {
                chartSection
                driftView
                summarySection
            } else {
                emptyStateView
            }
        }
    }

    private var refreshButton: some View {
        Button {
            Task { await viewModel.refresh() }
        } label: {
            Image(systemName: SystemImage.refresh)
        }
        .disabled(viewModel.isLoading)
        .accessibilityLabel(Strings.refresh)
        .accessibilityHint(Strings.refreshHint)
    }

    // MARK: - Chart

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: Layout.legendSpacing) {
            Text(Strings.subtitle(TrendViewModel.monthCount))
                .font(Typography.detail)
                .foregroundStyle(.secondary)

            readout
            chart
            legend
        }
    }

    /// Income rises above the axis in green, spending is mirrored below it in red, and
    /// the figure at the centre says what the gap between them came to that month.
    ///
    /// The whole period is on screen at once: the question is the shape over time, not
    /// any single month, and scrubbing moves the centre figure from month to month.
    private var chart: some View {
        TrendChartView(
            trends: viewModel.populatedTrends,
            balancePoints: viewModel.balancePoints,
            visibleSeries: viewModel.visibleSeries,
            valueRange: viewModel.plottedValueRange,
            focusedTrend: focusedTrend,
            selectedMonth: $selectedMonth
        )
        .frame(height: Layout.chartHeight)
    }

    // MARK: - Readout

    /// Sits above the plot rather than inside it, so no part of the chart is covered.
    @ViewBuilder
    private var readout: some View {
        if let trend = focusedTrend {
            let isPositive = trend.balance >= 0

            HStack(alignment: .firstTextBaseline, spacing: Layout.readoutRowSpacing) {
                Text(AmountFormatter.signedCurrency(trend.balance))
                    .font(Typography.insightAmount)
                    .foregroundStyle(isPositive ? TrendSeries.gainColor : TrendSeries.lossColor)

                Text(isPositive ? Strings.saved : Strings.overspent)
                    .font(Typography.detail)
                    .foregroundStyle(.secondary)

                Spacer()

                Text(monthLabel(trend.month))
                    .font(Typography.detail)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var legend: some View {
        HStack(spacing: Layout.legendSpacing) {
            ForEach(TrendSeries.allCases) { series in
                let isVisible = viewModel.visibleSeries.contains(series)

                Button {
                    viewModel.toggle(series)
                } label: {
                    HStack(spacing: Layout.legendItemSpacing) {
                        legendSwatch(for: series)

                        Text(series.title)
                            .font(Typography.detail)
                            .foregroundStyle(.primary)
                    }
                    .opacity(isVisible ? 1 : Layout.legendInactiveOpacity)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(series.title)
                .accessibilityHint(Strings.legendHint)
                .accessibilityAddTraits(isVisible ? [.isSelected, .isButton] : .isButton)
            }

            Spacer()
        }
    }

    @ViewBuilder
    private func legendSwatch(for series: TrendSeries) -> some View {
        if series == .balance {
            // Split swatch: the balance is blue when kept, orange when overspent.
            Circle()
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: TrendSeries.gainColor, location: Layout.swatchSplitLocation),
                            .init(color: TrendSeries.lossColor, location: Layout.swatchSplitLocation)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: Layout.legendDotSize, height: Layout.legendDotSize)
        } else {
            Circle()
                .fill(series.color)
                .frame(width: Layout.legendDotSize, height: Layout.legendDotSize)
        }
    }

    // MARK: - Drift

    @ViewBuilder
    private var driftView: some View {
        if let drift = viewModel.spendingDrift {
            let amount = AmountFormatter.wholeCurrency(abs(drift))
            let isUp = drift > 0

            Label {
                Text(driftMessage(drift, amount: amount))
                    .font(Typography.label)
            } icon: {
                Image(systemName: driftIcon(drift))
                    .foregroundStyle(isUp ? .red : .green)
            }
        }
    }

    private func driftMessage(_ drift: Double, amount: String) -> String {
        if drift > 0 {
            return Strings.spendingUp(amount)
        } else if drift < 0 {
            return Strings.spendingDown(amount)
        }
        return Strings.spendingStable
    }

    private func driftIcon(_ drift: Double) -> String {
        if drift > 0 {
            return SystemImage.trendUp
        } else if drift < 0 {
            return SystemImage.trendDown
        }
        return SystemImage.trendFlat
    }

    // MARK: - Summary

    private var summarySection: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: Layout.summaryColumnSpacing),
                GridItem(.flexible(), spacing: Layout.summaryColumnSpacing)
            ],
            spacing: Layout.summarySpacing
        ) {
            summaryCard(
                title: Strings.averageSpending,
                value: AmountFormatter.wholeCurrency(viewModel.averageSpending),
                tint: TrendSeries.debit.color
            )
            summaryCard(
                title: Strings.averageIncome,
                value: AmountFormatter.wholeCurrency(viewModel.averageIncome),
                tint: TrendSeries.credit.color
            )
            summaryCard(
                title: Strings.totalBalance,
                value: AmountFormatter.wholeCurrency(viewModel.totalBalance),
                tint: viewModel.totalBalance >= 0 ? TrendSeries.credit.color : TrendSeries.debit.color
            )
            summaryCard(
                title: Strings.overBudget,
                value: Strings.overBudgetValue(viewModel.overBudgetCount, viewModel.populatedTrends.count),
                tint: .blue
            )

            if let highest = viewModel.highestSpendingMonth {
                summaryCard(
                    title: Strings.highestMonth,
                    value: monthLabel(highest.month),
                    detail: AmountFormatter.wholeCurrency(highest.debit),
                    tint: TrendSeries.debit.color
                )
            }

            if let lowest = viewModel.lowestSpendingMonth {
                summaryCard(
                    title: Strings.lowestMonth,
                    value: monthLabel(lowest.month),
                    detail: AmountFormatter.wholeCurrency(lowest.debit),
                    tint: TrendSeries.credit.color
                )
            }
        }
    }

    private func summaryCard(
        title: String,
        value: String,
        detail: String? = nil,
        tint: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: Layout.cardSpacing) {
            Text(title)
                .font(Typography.insightName)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(Layout.summaryTitleMinimumScale)

            Text(value)
                .font(Typography.insightAmount)
                .foregroundStyle(.primary)

            if let detail {
                Text(detail)
                    .font(Typography.detail)
                    .foregroundStyle(tint)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.cardPadding)
        .background(
            GlassPanel(
                cornerRadius: Layout.cardCornerRadius,
                tint: tint,
                baseOpacity: Layout.cardBaseOpacity,
                trailingBaseOpacity: Layout.cardTrailingOpacity
            )
        )
        .accessibilityElement(children: .combine)
    }

    // MARK: - States

    private var loadingView: some View {
        VStack(spacing: Layout.stateSpacing) {
            ProgressView()

            Text(Strings.loading)
                .font(Typography.label)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Layout.statePadding)
    }

    private var failureView: some View {
        VStack(spacing: Layout.stateSpacing) {
            Image(systemName: SystemImage.warning)
                .font(.system(size: Layout.stateIconSize))
                .foregroundStyle(.secondary)

            Text(Strings.loadFailed)
                .font(Typography.headline)
                .foregroundStyle(.secondary)

            Button(Strings.retry) {
                Task { await viewModel.refresh() }
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel(Strings.retry)
            .accessibilityHint(Strings.retryHint)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Layout.statePadding)
    }

    private var emptyStateView: some View {
        VStack(spacing: Layout.stateSpacing) {
            Image(systemName: SystemImage.trendChart)
                .font(.system(size: Layout.stateIconSize))
                .foregroundStyle(.secondary)

            Text(Strings.noData)
                .font(Typography.headline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Layout.statePadding)
    }

    // MARK: - Helpers

    private func monthLabel(_ date: Date) -> String {
        date.monthName()
    }
}

// MARK: - Preview

#Preview("Trend") {
    NavigationStack {
        TrendView()
    }
}

#if DEBUG

/// Seeds the shared data manager before showing the screen, so the preview body stays
/// a single view expression (a `ViewBuilder` closure cannot contain `return`).
private struct TrendPreviewContainer: View {

    // MARK: - Properties

    init() {
        CarbureDataManager.shared.setPreviewMonthlyTrends(Self.sampleTrends)
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            TrendView()
        }
    }

    // MARK: - Sample Data

    /// Shaped like real data: mostly balanced months, one exceptional income, and a few
    /// months in deficit so the negative balance bars are visible.
    private static var sampleTrends: [MonthlyTrend] {
        let calendar = Calendar.current
        let thisMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: Date())) ?? Date()
        let figures: [(credit: Double, budget: Double, debit: Double)] = [
            (7800, 6500, 6400), (8100, 6500, 5900), (9600, 7500, 8000), (50, 6500, 5900),
            (7300, 6800, 5950), (7850, 6400, 5970), (7150, 6600, 7140), (21980, 0, 7300),
            (8960, 0, 9650), (8030, 0, 11590), (8160, 0, 6680), (40, 0, 10070),
            (5550, 6250, 6110), (7380, 4790, 5240), (8230, 6890, 8530), (10050, 8800, 8360),
            (7600, 6500, 7470), (8200, 7410, 6900), (7340, 6730, 6550), (24630, 6830, 7900),
            (7960, 6790, 7080), (12520, 8180, 9240), (40, 0, 8710), (8190, 7260, 4410)
        ]

        return figures.enumerated().compactMap { index, month -> MonthlyTrend? in
            let offset = figures.count - 1 - index
            guard let date = calendar.date(byAdding: .month, value: -offset, to: thisMonth) else { return nil }
            return MonthlyTrend(
                month: date,
                credit: month.credit,
                plannedBudget: month.budget,
                debit: month.debit
            )
        }
    }
}

#Preview("Trend - with data") {
    TrendPreviewContainer()
}

#endif
