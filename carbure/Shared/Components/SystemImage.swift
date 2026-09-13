import SwiftUI

/// Centralized repository of SF Symbol names used across the app.
///
/// Use `SystemImage.<name>` (string) when a `Image(systemName:)` is required, e.g.:
/// ```swift
/// Image(systemName: SystemImage.menu)
/// ```
///
/// Keeping symbol names centralized reduces typos and makes it easier to change icons globally.
struct SystemImage {
    // MARK: - Main / Navigation
    static let menu = "line.3.horizontal"
    static let transactions = "checkmark.rectangle.stack"
    static let budgetGauge = "gauge.open.with.lines.needle.33percent"
    static let insights = "wand.and.stars"

    // MARK: - Main navigation arrows
    static let arrowLeft = "arrowtriangle.left.fill"
    static let arrowRight = "arrowtriangle.right.fill"

    // MARK: - Budget Detail
    static let chevronLeft = "chevron.left"
    static let gear = "gearshape"
    static let chevronDownCircleFill = "chevron.down.circle.fill"
    static let chevronUpCircleFill = "chevron.up.circle.fill"
    static let chevronRight = "chevron.right"

    // MARK: - Trend
    static let trendChart = "chart.xyaxis.line"
    static let trendUp = "arrow.up.right"
    static let trendDown = "arrow.down.right"
    static let trendFlat = "arrow.right"
    static let refresh = "arrow.clockwise"
    static let warning = "exclamationmark.triangle"

    // MARK: - Settings / Misc
    static let serverRack = "server.rack"
    static let checkmarkCircleFill = "checkmark.circle.fill"

    // MARK: - Transactions
    static let tray = "tray"
    static let checkmarkSquareFill = "checkmark.square.fill"

    // MARK: - TransactionDetail actions (kept for clarity)
    static let categorize = "rectangle.stack.fill"
    static let point = "checkmark.square.fill"
}
