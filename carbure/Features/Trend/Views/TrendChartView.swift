//
//  TrendChartView.swift
//  carbure
//
//  Created by Ludovic Toinel on September 2026.
//

import SwiftUI
import Charts

/// The trend chart on its own: income above the axis in green, spending mirrored below
/// it in red, and the balance running between them, filled blue when the month was kept
/// and orange when it was overspent.
///
/// It takes its data rather than owning a ViewModel, so it can be rendered in isolation.
struct TrendChartView: View {

    // MARK: - Properties

    let trends: [MonthlyTrend]
    /// Balance samples including the zero crossings, so the two fills meet on the axis.
    let balancePoints: [BalancePoint]
    let visibleSeries: Set<TrendSeries>
    let valueRange: ClosedRange<Double>
    let focusedTrend: MonthlyTrend?
    @Binding var selectedMonth: Date?

    // MARK: - Constants

    private enum Layout {
        static let zeroLineWidth: CGFloat = 1
        static let areaLineWidth: CGFloat = 1.5
        static let areaOpacityTop: Double = 0.34
        static let areaOpacityBottom: Double = 0.04
        static let balanceAreaOpacityTop: Double = 0.55
        static let balanceAreaOpacityBottom: Double = 0.18
        static let balanceLineWidth: CGFloat = 2
        static let balanceLineOpacity: Double = 0.45
        static let selectionLineWidth: CGFloat = 1
        static let selectionDash: CGFloat = 3
        static let axisMonthStride: Int = 3
    }

    private enum Strings {
        static let monthAxis = NSLocalizedString("Month", comment: "Chart axis name")
        static let amountAxis = NSLocalizedString("Amount", comment: "Chart axis name")
        static let seriesAxis = NSLocalizedString("Series", comment: "Chart series name")
        static func chartValue(_ month: String, _ series: String, _ amount: String) -> String {
            String(format: NSLocalizedString("%@, %@: %@", comment: "Chart point accessibility value"), month, series, amount)
        }
    }

    // MARK: - Computed Properties

    /// The two areas facing each other across the axis, restricted to the visible ones.
    private var mirroredSeries: [TrendSeries] {
        TrendSeries.allCases.filter { visibleSeries.contains($0) && $0 != .balance }
    }

    // MARK: - Body

    var body: some View {
        Chart { chartContent }
            .chartLegend(.hidden)
            .chartYScale(domain: valueRange)
            .chartXSelection(value: $selectedMonth)
            .chartXAxis { monthAxis }
            .chartYAxis { amountAxis }
    }

    // MARK: - View Components

    /// Every mark of the chart, drawn back to front.
    @ChartContentBuilder
    private var chartContent: some ChartContent {
        zeroLine

        ForEach(mirroredSeries) { series in
            area(for: series)
            envelope(for: series)
        }

        if visibleSeries.contains(.balance) {
            balanceGainArea
            balanceLossArea
            balanceCurve
        }

        if let focusedTrend {
            selectionRule(at: focusedTrend)
        }
    }

    // MARK: - Chart Marks

    /// The two areas face each other across this line, so it has to be visible.
    private var zeroLine: some ChartContent {
        RuleMark(y: .value(Strings.amountAxis, 0))
            .foregroundStyle(.secondary)
            .lineStyle(StrokeStyle(lineWidth: Layout.zeroLineWidth))
    }

    private func area(for series: TrendSeries) -> some ChartContent {
        ForEach(trends) { trend in
            AreaMark(
                x: .value(Strings.monthAxis, trend.month),
                y: .value(Strings.amountAxis, series.plottedValue(in: trend)),
                series: .value(Strings.seriesAxis, series.rawValue)
            )
            .foregroundStyle(gradient(for: series))
            .interpolationMethod(.linear)
            .accessibilityLabel(monthLabel(trend.month))
            .accessibilityValue(pointDescription(for: series, in: trend))
        }
    }

    /// Thin stroke along the top of each area, so its shape stays readable where the
    /// fill has faded out towards the axis.
    private func envelope(for series: TrendSeries) -> some ChartContent {
        ForEach(trends) { trend in
            LineMark(
                x: .value(Strings.monthAxis, trend.month),
                y: .value(Strings.amountAxis, series.plottedValue(in: trend)),
                series: .value(Strings.seriesAxis, "\(series.rawValue).envelope")
            )
            .foregroundStyle(series.color)
            .lineStyle(StrokeStyle(lineWidth: Layout.areaLineWidth, lineJoin: .round))
            .interpolationMethod(.linear)
        }
    }

    /// Part of the balance curve above the axis: what was kept that month.
    ///
    /// The gain and the loss are two clamped series rather than one two-tone area,
    /// because a single `AreaMark` series carries a single fill. Each one needs its own
    /// `series` value, otherwise Charts folds them into a single shape.
    private var balanceGainArea: some ChartContent {
        ForEach(balancePoints) { point in
            AreaMark(
                x: .value(Strings.monthAxis, point.date),
                yStart: .value(Strings.amountAxis, 0),
                yEnd: .value(Strings.amountAxis, max(point.value, 0)),
                series: .value(Strings.seriesAxis, "balance.gain")
            )
            .foregroundStyle(balanceGradient(color: TrendSeries.gainColor, above: true))
            .interpolationMethod(.linear)
        }
    }

    /// Part of the balance curve below the axis: what was spent beyond income.
    private var balanceLossArea: some ChartContent {
        ForEach(balancePoints) { point in
            AreaMark(
                x: .value(Strings.monthAxis, point.date),
                yStart: .value(Strings.amountAxis, min(point.value, 0)),
                yEnd: .value(Strings.amountAxis, 0),
                series: .value(Strings.seriesAxis, "balance.loss")
            )
            .foregroundStyle(balanceGradient(color: TrendSeries.lossColor, above: false))
            .interpolationMethod(.linear)
        }
    }

    /// Neutral stroke on purpose: the fill carries the meaning, and a blue line running
    /// over an orange fill would contradict it.
    private var balanceCurve: some ChartContent {
        ForEach(balancePoints) { point in
            LineMark(
                x: .value(Strings.monthAxis, point.date),
                y: .value(Strings.amountAxis, point.value),
                series: .value(Strings.seriesAxis, "balance.curve")
            )
            .foregroundStyle(.primary.opacity(Layout.balanceLineOpacity))
            .lineStyle(StrokeStyle(lineWidth: Layout.balanceLineWidth, lineJoin: .round))
            .interpolationMethod(.linear)
        }
    }

    private func selectionRule(at trend: MonthlyTrend) -> some ChartContent {
        RuleMark(x: .value(Strings.monthAxis, trend.month))
            .foregroundStyle(.secondary)
            .lineStyle(StrokeStyle(lineWidth: Layout.selectionLineWidth, dash: [Layout.selectionDash]))
    }

    // MARK: - Axes

    private var monthAxis: some AxisContent {
        AxisMarks(values: .stride(by: .month, count: Layout.axisMonthStride)) { _ in
            AxisGridLine()
            AxisValueLabel(format: .dateTime.month(.narrow).year(.twoDigits))
        }
    }

    private var amountAxis: some AxisContent {
        AxisMarks { value in
            AxisGridLine()
            AxisValueLabel {
                if let amount = value.as(Double.self) {
                    Text(AmountFormatter.compactCurrency(amount))
                }
            }
        }
    }

    // MARK: - Styling

    /// Gradient fading towards the axis: strongest at the far edge of the area.
    private func gradient(for series: TrendSeries) -> LinearGradient {
        let stops = [
            series.color.opacity(Layout.areaOpacityTop),
            series.color.opacity(Layout.areaOpacityBottom)
        ]

        return LinearGradient(
            colors: series == .credit ? stops : stops.reversed(),
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// Gradient for the balance fills, strongest at the axis and fading away from it.
    private func balanceGradient(color: Color, above: Bool) -> LinearGradient {
        let stops = [
            color.opacity(Layout.balanceAreaOpacityTop),
            color.opacity(Layout.balanceAreaOpacityBottom)
        ]

        return LinearGradient(
            colors: above ? stops : stops.reversed(),
            startPoint: .top,
            endPoint: .bottom
        )
    }

    // MARK: - Helpers

    private func monthLabel(_ date: Date) -> String {
        date.monthName()
    }

    private func pointDescription(for series: TrendSeries, in trend: MonthlyTrend) -> String {
        Strings.chartValue(
            monthLabel(trend.month),
            series.title,
            AmountFormatter.wholeCurrency(series.value(in: trend))
        )
    }
}
