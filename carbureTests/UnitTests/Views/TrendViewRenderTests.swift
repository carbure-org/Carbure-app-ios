//
//  TrendViewRenderTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on September 2026.
//

import XCTest
import SwiftUI
import Charts
@testable import carbure

/// Renders the trend screen off-screen so its chart can be inspected without a device
/// and without signing in.
@MainActor
final class TrendViewRenderTests: XCTestCase {

    private enum Render {
        static let width: CGFloat = 393
        static let height: CGFloat = 320
        static let scale: CGFloat = 2
        static let fileName = "trend.png"
    }

    /// Months shaped like real data: mostly balanced, one exceptional income, a few deficits.
    private func sampleTrends() -> [MonthlyTrend] {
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

        return figures.enumerated().compactMap { index, month in
            let offset = figures.count - 1 - index
            guard let date = calendar.date(byAdding: .month, value: -offset, to: thisMonth) else { return nil }
            return MonthlyTrend(month: date, credit: month.credit, plannedBudget: month.budget, debit: month.debit)
        }
    }

    private func attach<V: View>(_ view: V, named name: String) throws {
        let renderer = ImageRenderer(content: view.frame(width: Render.width, height: Render.height))
        renderer.scale = Render.scale

        let image = try XCTUnwrap(renderer.uiImage, "ImageRenderer produced no image for \(name)")
        let data = try XCTUnwrap(image.pngData(), "No PNG representation for \(name)")

        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testTrendChart_Renders() throws {
        let trends = sampleTrends()
        let range = -13000.0...27000.0

        try attach(
            TrendChartView(
                trends: trends,
                balancePoints: TrendViewModel.balancePoints(for: trends),
                visibleSeries: Set(TrendSeries.allCases),
                valueRange: range,
                focusedTrend: trends.last,
                selectedMonth: .constant(nil)
            )
            .padding(),
            named: "chart-all"
        )

        try attach(
            TrendChartView(
                trends: trends,
                balancePoints: TrendViewModel.balancePoints(for: trends),
                visibleSeries: [.balance],
                valueRange: range,
                focusedTrend: nil,
                selectedMonth: .constant(nil)
            )
            .padding(),
            named: "chart-balance-only"
        )
    }
}
