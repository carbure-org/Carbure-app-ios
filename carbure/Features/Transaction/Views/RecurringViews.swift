//
//  RecurringViews.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import SwiftUI

// MARK: - Bar

/// Above the transactions of the month: how many are recurring, and a filter to see only them.
struct RecurringBar: View {

    @EnvironmentObject private var viewModel: TransactionViewModel

    private enum Layout {
        static let spacing: CGFloat = 12
        static let textSpacing: CGFloat = 2
        static let horizontalPadding: CGFloat = 4
        static let verticalPadding: CGFloat = 4
    }

    private enum Strings {
        static let only = NSLocalizedString("Only these", comment: "Filter showing only the recurring transactions")
        static let onlyHint = NSLocalizedString("Shows only the recurring transactions", comment: "Recurring filter accessibility hint")
        static let separator = " · "
        static func count(_ count: Int) -> String {
            String.localizedStringWithFormat(NSLocalizedString("%d recurring transactions", comment: "Number of recurring transactions of the month"), count)
        }
        static func received(_ count: Int) -> String {
            String.localizedStringWithFormat(NSLocalizedString("%d received", comment: "Number of recurring transactions received"), count)
        }
        static func expected(_ count: Int) -> String {
            String.localizedStringWithFormat(NSLocalizedString("%d expected", comment: "Number of recurring transactions still expected"), count)
        }
        static func missing(_ count: Int) -> String {
            String.localizedStringWithFormat(NSLocalizedString("%d missing", comment: "Number of recurring transactions not seen in a past month"), count)
        }
    }

    private var details: String {
        let expected = viewModel.expectedSeries.count
        let received = Strings.received(viewModel.recurringSeries.count - expected)
        guard expected > 0 else { return received }
        return received + Strings.separator + (viewModel.isPastMonth ? Strings.missing(expected) : Strings.expected(expected))
    }

    var body: some View {
        HStack(spacing: Layout.spacing) {
            Image(systemName: SystemImage.recurring)
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Layout.textSpacing) {
                Text(Strings.count(viewModel.recurringSeries.count))
                    .font(Typography.subheadline.weight(.semibold))
                Text(details)
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)

            Spacer(minLength: 0)

            Toggle(Strings.only, isOn: $viewModel.recurringOnly)
                .toggleStyle(.button)
                .buttonBorderShape(.capsule)
                .font(Typography.subheadline)
                .accessibilityHint(Strings.onlyHint)
        }
        .padding(.horizontal, Layout.horizontalPadding)
        .padding(.vertical, Layout.verticalPadding)
    }
}

// MARK: - Expected Series

/// The recurring series not seen in the month: still expected, or missing once it is over.
struct ExpectedSeriesSection: View {

    let series: [RecurringSeries]
    let isPastMonth: Bool

    private enum Layout {
        static let spacing: CGFloat = 8
        static let titleTopPadding: CGFloat = 12
        static let titleLeadingPadding: CGFloat = 4
    }

    private enum Strings {
        static let expected = NSLocalizedString("Expected this month", comment: "Title of the recurring transactions not seen yet")
        static let missing = NSLocalizedString("Missing this month", comment: "Title of the recurring transactions not seen in a past month")
    }

    var body: some View {
        VStack(spacing: Layout.spacing) {
            Text(isPastMonth ? Strings.missing : Strings.expected)
                .font(Typography.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, Layout.titleTopPadding)
                .padding(.leading, Layout.titleLeadingPadding)
                .accessibilityAddTraits(.isHeader)

            // Two series may have the same label, day and amount but its sign
            ForEach(Array(series.enumerated()), id: \.offset) { _, series in
                ExpectedSeriesRow(series: series)
            }
        }
    }
}

/// A series not seen in the month, with its usual day and amount.
private struct ExpectedSeriesRow: View {

    let series: RecurringSeries
    @EnvironmentObject private var categoryViewModel: CategoryViewModel

    private enum Layout {
        static let spacing: CGFloat = 12
        static let textSpacing: CGFloat = 4
        static let padding: CGFloat = 12
        static let iconTileSize: CGFloat = 42
        static let iconSize: CGFloat = 22
        static let iconCornerRadius: CGFloat = 10
        static let labelLineLimit = 2
    }

    private enum Strings {
        static let approximately = "≈ "
        static func day(_ day: Int) -> String {
            String(format: NSLocalizedString("around the %d", comment: "Usual day of the month of a recurring transaction"), day)
        }
    }

    private var amount: String {
        let usual = AmountFormatter.signedCurrency(series.usualAmount)
        return series.variable ? Strings.approximately + usual : usual
    }

    var body: some View {
        let category = categoryViewModel.category(for: series.category)
        let color = categoryViewModel.swiftUIColor(for: category)
        HStack(spacing: Layout.spacing) {
            CategoryIconTile(
                icon: category.displayIcon,
                color: color,
                size: Layout.iconTileSize,
                iconSize: Layout.iconSize,
                cornerRadius: Layout.iconCornerRadius
            )

            VStack(alignment: .leading, spacing: Layout.textSpacing) {
                Text(series.label)
                    .font(Typography.rowLabel)
                    .foregroundStyle(.gray)
                    .lineLimit(Layout.labelLineLimit)
                Text(Strings.day(series.day))
                    .font(Typography.rowDate)
                    .foregroundStyle(.gray)
            }

            Spacer(minLength: 0)

            Text(amount)
                .font(Typography.rowAmount)
                .foregroundStyle(TransactionRowView.amountColor(series.usualAmount))
        }
        .padding(Layout.padding)
        .background(GlassRowBackground(tint: color))
        .accessibilityElement(children: .combine)
    }
}
