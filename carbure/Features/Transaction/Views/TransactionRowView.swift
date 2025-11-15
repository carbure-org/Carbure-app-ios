//
//  TransactionRowView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

struct TransactionRowView: View {
    
    // MARK: - Properties
    
    @Binding var transaction: Transaction
    @StateObject private var transactionViewModel = TransactionViewModel()
    @StateObject private var categoryViewModel = CategoryViewModel()
    
    // MARK: - Constants
    
    private enum Layout {
        static let iconSize: CGFloat = 20
        static let iconPadding: CGFloat = 8
        static let iconTrailingPadding: CGFloat = 8
        static let checkmarkSize: CGFloat = 8
        static let checkmarkPadding: CGFloat = 1
        static let rowSpacing: CGFloat = 0
        static let checkmarkOpacity: Double = 0.6
        static let infoSpacing: CGFloat = 2
    }
    
    private enum Typography {
        static let label = Font.system(size: 12)
        static let date = Font.system(size: 10).italic()
        static let amount = Font.system(size: 12, weight: .bold)
    }
    
    private enum Strings {
        static func accessibilityLabel(_ label: String, _ amount: String, _ date: String) -> String {
            "\(label), \(amount), \(date)"
        }
        static let pointedHint = "Transaction already pointed"
        static let notPointedHint = "Tap to view details"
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
        transactionViewModel.formattedDate(for: transaction)
    }
    
    private var formattedAmount: String {
        transactionViewModel.formattedAmount(for: transaction)
    }
    
    private var amountColor: Color {
        transactionViewModel.swiftUIColor(for: transaction)
    }
    
    // MARK: - Body
    
    var body: some View {
        HStack(spacing: Layout.rowSpacing) {
            categoryIconView
            transactionInfoView
            amountView
            Spacer()
        }
        .task {
            await loadData()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Strings.accessibilityLabel(transaction.label, formattedAmount, formattedDate))
        .accessibilityHint(isPointed ? Strings.pointedHint : Strings.notPointedHint)
    }
    
    // MARK: - View Components
    
    private var categoryIconView: some View {
        ZStack(alignment: .bottomTrailing) {
            Image(systemName: categoryIcon)
                .font(.headline)
                .frame(width: Layout.iconSize, height: Layout.iconSize)
                .padding(Layout.iconPadding)
                .background(categoryColor)
                .foregroundColor(.white)
            
            if isPointed {
                checkmarkBadge
            }
        }
        .padding(.trailing, Layout.iconTrailingPadding)
    }
    
    private var checkmarkBadge: some View {
        Image(systemName: "checkmark.square.fill")
            .resizable()
            .frame(width: Layout.checkmarkSize, height: Layout.checkmarkSize)
            .padding(Layout.checkmarkPadding)
            .foregroundColor(.white)
            .opacity(Layout.checkmarkOpacity)
    }
    
    private var transactionInfoView: some View {
        VStack(alignment: .leading, spacing: Layout.infoSpacing) {
            Text(transaction.label)
                .font(Typography.label)
                .foregroundStyle(.gray)
                .lineLimit(2)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text(formattedDate)
                .font(Typography.date)
                .foregroundStyle(.gray)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    private var amountView: some View {
        Text(formattedAmount)
            .font(Typography.amount)
            .foregroundColor(amountColor)
            .frame(alignment: .trailing)
    }
    
    // MARK: - Actions
    
    private func loadData() async {
        await categoryViewModel.loadCategories()
    }
}

// MARK: - Preview

#Preview("Debit Transaction") {
    @Previewable @State var transaction = Transaction(
        id: 1,
        date: "2025-11-14",
        rdate: "2025-11-14",
        type: 0,
        label: "Supermarket",
        category: 1,
        amount: -50.0,
        card: "Visa",
        pointed: 0
    )
    
    TransactionRowView(transaction: $transaction)
        .padding()
}

#Preview("Credit Transaction") {
    @Previewable @State var transaction = Transaction(
        id: 2,
        date: "2025-11-14",
        rdate: "2025-11-14",
        type: 1,
        label: "Salary",
        category: 2,
        amount: 2000.0,
        card: "",
        pointed: 1
    )
    
    TransactionRowView(transaction: $transaction)
        .padding()
}

#Preview("Pointed Transaction") {
    @Previewable @State var transaction = Transaction(
        id: 3,
        date: "2025-11-14",
        rdate: "2025-11-14",
        type: 0,
        label: "Restaurant",
        category: 3,
        amount: -35.50,
        card: "Mastercard",
        pointed: 1
    )
    
    TransactionRowView(transaction: $transaction)
        .padding()
}
