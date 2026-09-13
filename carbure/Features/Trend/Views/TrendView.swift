//
//  TrendView.swift
//  carbure
//
//  Created by Ludovic Toinel on September 2026.
//

import SwiftUI
import Charts

/// Month-by-month evolution of income, planned budget and spending over the last two years.
struct TrendView: View {

    // MARK: - Properties

    @StateObject private var viewModel = TrendViewModel()

    // MARK: - Constants

    private enum Layout {
        static let sectionSpacing: CGFloat = 20
        static let chartHeight: CGFloat = 260
        static let lineWidth: CGFloat = 2
        static let symbolSize: CGFloat = 28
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
        static let progressBarWidth: CGFloat = 220
        static let axisMonthStride: Int = 3
    }

    private enum Strings {
        static let title = NSLocalizedString("Trend", comment: "Trend screen title")
        static func subtitle(_ months: Int) -> String {
            String(format: NSLocalizedString("Last %d months", comment: "Trend period subtitle"), months)
        }
        static let monthAxis = NSLocalizedString("Month", comment: "Chart axis name")
        static let amountAxis = NSLocalizedString("Amount", comment: "Chart axis name")
        static let seriesAxis = NSLocalizedString("Series", comment: "Chart series name")
        static let loading = NSLocalizedString("Loading your history...", comment: "Trend loading message")
        static let loadFailed = NSLocalizedString("Unable to load your history", comment: "Trend failure message")
        static let retry = NSLocalizedString("Retry", comment: "Retry button")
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

    // MARK: - Body

    var body: some View {
        ScrollView {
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
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(Strings.title)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await viewModel.refresh() }
                } label: {
                    Image(systemName: SystemImage.refresh)
                }
                .disabled(viewModel.isLoading)
                .accessibilityLabel(Strings.refresh)
            }
        }
        .task {
            await viewModel.loadIfNeeded()
        }
    }

    // MARK: - Chart

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: Layout.legendSpacing) {
            Text(Strings.subtitle(TrendViewModel.monthCount))
                .font(Typography.detail)
                .foregroundStyle(.secondary)

            chart
            legend
        }
    }

    private var chart: some View {
        Chart {
            ForEach(viewModel.populatedTrends) { trend in
                ForEach(viewModel.plottedSeries) { series in
                    LineMark(
                        x: .value(Strings.monthAxis, trend.month, unit: .month),
                        y: .value(Strings.amountAxis, series.value(in: trend))
                    )
                    .foregroundStyle(by: .value(Strings.seriesAxis, series.title))
                    .lineStyle(StrokeStyle(lineWidth: Layout.lineWidth, lineJoin: .round))
                    .interpolationMethod(.monotone)
                    .symbol(by: .value(Strings.seriesAxis, series.title))
                    .symbolSize(Layout.symbolSize)
                    .accessibilityLabel(monthLabel(trend.month))
                    .accessibilityValue(
                        Strings.chartValue(
                            monthLabel(trend.month),
                            series.title,
                            AmountFormatter.wholeCurrency(series.value(in: trend))
                        )
                    )
                }
            }
        }
        .chartForegroundStyleScale(seriesColorScale)
        .chartLegend(.hidden)
        .chartXAxis {
            AxisMarks(values: .stride(by: .month, count: Layout.axisMonthStride)) { value in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.month(.narrow).year(.twoDigits))
            }
        }
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(AmountFormatter.compactCurrency(amount))
                    }
                }
            }
        }
        .frame(height: Layout.chartHeight)
    }

    /// Maps each series title to its colour, so hiding a series keeps the others' colours.
    private var seriesColorScale: KeyValuePairs<String, Color> {
        [
            TrendSeries.credit.title: TrendSeries.credit.color,
            TrendSeries.plannedBudget.title: TrendSeries.plannedBudget.color,
            TrendSeries.debit.title: TrendSeries.debit.color
        ]
    }

    private var legend: some View {
        HStack(spacing: Layout.legendSpacing) {
            ForEach(TrendSeries.allCases) { series in
                let isVisible = viewModel.visibleSeries.contains(series)

                Button {
                    viewModel.toggle(series)
                } label: {
                    HStack(spacing: Layout.legendItemSpacing) {
                        Circle()
                            .fill(series.color)
                            .frame(width: Layout.legendDotSize, height: Layout.legendDotSize)

                        Text(series.title)
                            .font(Typography.detail)
                            .foregroundStyle(.primary)
                    }
                    .opacity(isVisible ? 1 : Layout.legendInactiveOpacity)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isVisible ? [.isSelected, .isButton] : .isButton)
            }

            Spacer()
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
                tint: TrendSeries.plannedBudget.color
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
                .minimumScaleFactor(0.8)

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
            ProgressView(value: viewModel.progress, total: 1.0)
                .frame(width: Layout.progressBarWidth)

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

#Preview("Trend - with data") {
    let calendar = Calendar.current
    let thisMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: Date())) ?? Date()
    let sample = (0..<TrendViewModel.monthCount).compactMap { offset -> MonthlyTrend? in
        guard let month = calendar.date(byAdding: .month, value: -offset, to: thisMonth) else { return nil }
        let wave = Double((offset * 37) % 400)
        return MonthlyTrend(
            month: month,
            credit: 3200 + wave,
            plannedBudget: 2400,
            debit: 1900 + wave
        )
    }.reversed()

    CarbureDataManager.shared.setPreviewMonthlyTrends(Array(sample))

    return NavigationStack {
        TrendView()
    }
}
