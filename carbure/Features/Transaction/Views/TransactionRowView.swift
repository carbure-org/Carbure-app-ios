//
//  TransactionRowView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI

struct TransactionRowView: View {
    // MARK: - Properties
    let transaction: Transaction
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
    
    // MARK: - Constants
    
    private enum Layout {
        static let iconSize: CGFloat = 22
        static let iconPadding: CGFloat = 10
        static let iconTrailingPadding: CGFloat = 12
        static let iconCornerRadius: CGFloat = 10
        static let checkmarkSize: CGFloat = 10
        static let checkmarkPadding: CGFloat = 2
        static let rowSpacing: CGFloat = 0
        static let rowPadding: CGFloat = 12
        static let rowCornerRadius: CGFloat = 14
        static let checkmarkOpacity: Double = 0.8
        static let infoSpacing: CGFloat = 4
        static let labelLineLimit = 2
        static let backgroundTopOpacity: Double = 0.9
        static let backgroundBottomOpacity: Double = 0.7
        static let highlightStrongOpacity: Double = 0.3
        static let highlightSoftOpacity: Double = 0.05
        static let borderStrongOpacity: Double = 0.5
        static let borderSoftOpacity: Double = 0.1
        static let borderTintOpacity: Double = 0.2
        static let borderWidth: CGFloat = 0.5
        static let shadowOpacity: Double = 0.1
        static let shadowRadius: CGFloat = 4
        static let shadowYOffset: CGFloat = 2
    }
    
    // Thresholds for amount display logic
    private enum Thresholds {
        /// Amount less than this value is considered a 'danger' negative amount (render red)
        static let negativeDanger: Double = -100.0
    }
    
    private enum Strings {
        static func accessibilityLabel(_ label: String, _ amount: String, _ date: String) -> String {
            String(format: NSLocalizedString("TRANSACTION_ACCESSIBILITY_FORMAT", comment: "Accessibility format: label, amount, date"), label, amount, date)
        }
        static let pointedHint = NSLocalizedString("Transaction already pointed", comment: "Transaction pointed hint")
        static let notPointedHint = NSLocalizedString("Tap to view details", comment: "Not pointed hint")
    }
    
    // MARK: - Computed Properties
    
    private var category: Category {
        categoryViewModel.category(for: transaction.category)
    }
    
    private var categoryIcon: String {
        category.displayIcon
    }
    
    private var categoryColor: Color {
        categoryViewModel.swiftUIColor(for: category)
    }
    
    private var isPointed: Bool {
        transaction.isPointed
    }
    
    private var formattedDate: String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"

        guard let date = dateFormatter.date(from: transaction.rdate) else {
            return transaction.rdate
        }

        let displayFormatter = DateFormatter()
        displayFormatter.dateStyle = .medium
        displayFormatter.timeStyle = .none
        displayFormatter.locale = Locale.current

        return displayFormatter.string(from: date)
    }
    
    private var formattedAmount: String {
        AmountFormatter.signedCurrency(transaction.amount)
    }
    
    private var amountColor: Color {
        let value = transaction.amount
        if value < Thresholds.negativeDanger {
            // large negative (more negative than -100€)
            return .red
        } else if value >= Thresholds.negativeDanger && value <= 0 {
            // moderate negative up to zero (inclusive)
            return .primary
        } else {
            // positive amounts
            return .green
        }
    }
    
    // MARK: - Body
    
    // The pointed checkmark badge brings an automatic Selected trait; the hint already
    // says the transaction is pointed, and Selected marks the row opened on iPad: removed.
    var body: some View {
        rowContent
            .padding(Layout.rowPadding)
            .background(rowBackground)
            .shadow(color: categoryColor.opacity(Layout.shadowOpacity), radius: Layout.shadowRadius, x: 0, y: Layout.shadowYOffset)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(Strings.accessibilityLabel(transaction.label, formattedAmount, formattedDate))
            .accessibilityHint(isPointed ? Strings.pointedHint : Strings.notPointedHint)
            .accessibilityRemoveTraits(.isSelected)
    }
    
    // MARK: - View Components

    private var rowContent: some View {
        HStack(spacing: Layout.rowSpacing) {
            categoryIconView
            transactionInfoView
            Spacer()
            amountView
        }
    }

    /// Glass card behind the row: a translucent base, a highlight and a gradient border.
    private var rowBackground: some View {
        ZStack {
            // Base glass fill
            RoundedRectangle(cornerRadius: Layout.rowCornerRadius)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(.systemBackground).opacity(Layout.backgroundTopOpacity),
                            Color(.systemBackground).opacity(Layout.backgroundBottomOpacity)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Glass highlight
            RoundedRectangle(cornerRadius: Layout.rowCornerRadius)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(Layout.highlightStrongOpacity),
                            Color.white.opacity(Layout.highlightSoftOpacity),
                            Color.clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                )

            // Glass border
            RoundedRectangle(cornerRadius: Layout.rowCornerRadius)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(Layout.borderStrongOpacity),
                            Color.white.opacity(Layout.borderSoftOpacity),
                            categoryColor.opacity(Layout.borderTintOpacity)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: Layout.borderWidth
                )
        }
    }

    private var categoryIconView: some View {
        ZStack(alignment: .bottomTrailing) {
            CategoryIconTile(
                icon: categoryIcon,
                color: categoryColor,
                size: Layout.iconSize + Layout.iconPadding * 2,
                iconSize: Layout.iconSize,
                cornerRadius: Layout.iconCornerRadius
            )

            if isPointed {
                checkmarkBadge
            }
        }
        .padding(.trailing, Layout.iconTrailingPadding)
    }
    
    private var checkmarkBadge: some View {
        Image(systemName: SystemImage.checkmarkSquareFill)
            .resizable()
            .frame(width: Layout.checkmarkSize, height: Layout.checkmarkSize)
            .padding(Layout.checkmarkPadding)
            .foregroundColor(.white)
            .opacity(Layout.checkmarkOpacity)
    }
    
    private var transactionInfoView: some View {
        VStack(alignment: .leading, spacing: Layout.infoSpacing) {
            Text(transaction.label)
                .font(Typography.rowLabel)
                .foregroundStyle(.gray)
                .lineLimit(Layout.labelLineLimit)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text(formattedDate)
                .font(Typography.rowDate)
                .foregroundStyle(.gray)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    private var amountView: some View {
        Text(formattedAmount)
            .font(Typography.rowAmount)
            .foregroundColor(amountColor)
            .frame(alignment: .trailing)
    }
}

// MARK: - Preview

#Preview("Debit Transaction") {
    let transaction = Transaction(id: 1, date: "2025-11-14", rdate: "2025-11-14", type: 0, label: "Supermarket", category: 1, amount: -50.0, card: "Visa", pointed: 0)
    TransactionRowView(transaction: transaction).environmentObject(CategoryViewModel())
}

#Preview("Credit Transaction") {
    let transaction = Transaction(id: 2, date: "2025-11-14", rdate: "2025-11-14", type: 1, label: "Salary", category: 2, amount: 2000.0, card: "", pointed: 1)
    TransactionRowView(transaction: transaction).environmentObject(CategoryViewModel())
}

#Preview("Pointed Transaction") {
    let transaction = Transaction(id: 3, date: "2025-11-14", rdate: "2025-11-14", type: 0, label: "Restaurant", category: 3, amount: -35.50, card: "Mastercard", pointed: 1)
    TransactionRowView(transaction: transaction).environmentObject(CategoryViewModel())
}
