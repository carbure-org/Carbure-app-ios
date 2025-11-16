//
//  TransactionDetailView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

struct TransactionDetailView: View {
    
    // MARK: - Properties
    
    @Binding var transaction: Transaction
    @StateObject private var transactionViewModel = TransactionViewModel()
    @StateObject private var categoryViewModel = CategoryViewModel()
    @Environment(\.dismiss) private var dismiss
    
    // MARK: - Constants
    
    private enum Layout {
        static let iconSize: CGFloat = 40
        static let iconPadding: CGFloat = 20
        static let gradientOpacity: Double = 0.2
        static let labelPadding: CGFloat = 20
        static let borderWidth: CGFloat = 1
        static let labelOpacity: Double = 0.2
        static let standardPadding: CGFloat = 10
        static let buttonPadding: CGFloat = 5
    }
    
    private enum Typography {
        static let icon = Font.title
        static let amount = Font.title2
        static let label = Font.subheadline
        static let detail = Font.caption
    }
    
    private enum Strings {
        static let backLabel = "Back"
        static let backHint = "Returns to previous screen"
        static let categorizeButton = "Categoriser"
        static let pointButton = "Pointer"
        static let categorizeIcon = "rectangle.stack.fill"
        static let pointIcon = "checkmark.square.fill"
    }
    
    // MARK: - Computed Properties
    
    private var category: Category {
        categoryViewModel.category(for: transaction.category)
    }
    
    private var categoryColor: Color {
        categoryViewModel.swiftUIColor(for: category)
    }
    
    private var categoryIcon: String {
        category.displayIcon
    }
    
    private var formattedAmount: String {
        transactionViewModel.formattedAmount(for: transaction)
    }
    
    private var formattedDate: String {
        transactionViewModel.formattedDate(for: transaction)
    }
    
    private var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [.white, categoryColor],
            startPoint: .top,
            endPoint: .bottom
        )
    }
    
    // MARK: - Body
    
    var body: some View {
        ZStack {
            backgroundGradient
                .opacity(Layout.gradientOpacity)
            
            VStack(spacing: 0) {
                categoryHeaderView
                amountView
                labelView
                dateView
                cardView
                Spacer()
                actionButtons
            }
        }
        .task {
            await categoryViewModel.loadCategories()
        }
    }
    
    // MARK: - View Components
    
    private var categoryHeaderView: some View {
        HStack {
            
            Spacer()

            Image(systemName: categoryIcon)
                .font(Typography.icon)
                .frame(width: Layout.iconSize, height: Layout.iconSize)
                .foregroundColor(categoryColor)
            
            Text(category.name)
                .font(Typography.icon)
                .foregroundColor(categoryColor)
            
            Spacer()
            
        }
        .padding(.horizontal, Layout.labelPadding)
        .padding(.vertical, Layout.iconPadding)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Category: \(category.name)")
    }
    
    private var amountView: some View {
        Text(formattedAmount)
            .font(Typography.amount)
            .padding(Layout.standardPadding)
            .accessibilityLabel("Amount: \(formattedAmount)")
    }
    
    private var labelView: some View {
        GeometryReader { geometry in
            Text(transaction.label)
                .font(Typography.label)
                .foregroundColor(.primary)
                .padding(Layout.labelPadding)
                .frame(width: geometry.size.width * 0.8)
                .background(
                    ZStack {
                        // Liquid glass effect
                        RoundedRectangle(cornerRadius: 16)
                            .fill(categoryColor.opacity(0.1))
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(.ultraThinMaterial)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(
                                        LinearGradient(
                                            colors: [
                                                categoryColor.opacity(0.5),
                                                categoryColor.opacity(0.2)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1.5
                                    )
                            )
                            .shadow(color: categoryColor.opacity(0.2), radius: 8, x: 0, y: 4)
                            .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
                    }
                )
                .frame(width: geometry.size.width, alignment: .center)
                .accessibilityLabel("Description: \(transaction.label)")
        }
        .frame(height: 60)
    }
    
    private var dateView: some View {
        Text(formattedDate)
            .font(Typography.detail)
            .padding(Layout.standardPadding)
            .accessibilityLabel("Date: \(formattedDate)")
    }
    
    private var cardView: some View {
        Text(transaction.card)
            .font(Typography.detail)
            .padding(Layout.standardPadding)
            .accessibilityLabel("Card: \(transaction.card)")
    }
    
    private var actionButtons: some View {
        HStack {
            categorizeButton
            pointButton
        }
    }
    
    private var categorizeButton: some View {
        NavigationLink {
            CategoryListView(transaction: $transaction, parentCategory: 0)
        } label: {
            HStack {
                Image(systemName: Strings.categorizeIcon)
                Text(Strings.categorizeButton)
            }
            .frame(maxWidth: .infinity)
            .padding(Layout.buttonPadding)
        }
        .padding(Layout.labelPadding)
        .tint(categoryColor)
        .buttonStyle(.borderedProminent)
        .accessibilityLabel(Strings.categorizeButton)
        .accessibilityHint("Change the transaction category")
    }
    
    private var pointButton: some View {
        Button(action: { pointTransaction() }) {
            HStack {
                Image(systemName: Strings.pointIcon)
                Text(Strings.pointButton)
            }
            .frame(maxWidth: .infinity)
            .padding(Layout.buttonPadding)
        }
        .padding(Layout.labelPadding)
        .tint(categoryColor)
        .buttonStyle(.borderedProminent)
        .disabled(transaction.isPointed)
        .accessibilityLabel(Strings.pointButton)
        .accessibilityHint(transaction.isPointed ? "Transaction already pointed" : "Mark transaction as pointed")
    }
    
    // MARK: - Actions
    
    private func pointTransaction() {
        Task {
            await transactionViewModel.pointTransaction(transaction)
            transaction.setPointed()
        }
    }
}

// MARK: - Preview

#Preview("Debit Transaction") {
    @Previewable @State var transaction = Transaction(
        id: 1,
        date: "2025-11-14",
        rdate: "2025-11-14",
        type: 0,
        label: "Supermarket Shopping",
        category: 1,
        amount: -85.50,
        card: "Visa *1234",
        pointed: 0
    )
    
    NavigationStack {
        TransactionDetailView(transaction: $transaction)
    }
}

#Preview("Pointed Transaction") {
    @Previewable @State var transaction = Transaction(
        id: 2,
        date: "2025-11-13",
        rdate: "2025-11-13",
        type: 0,
        label: "Restaurant Dinner",
        category: 2,
        amount: -45.00,
        card: "Mastercard *5678",
        pointed: 1
    )
    
    NavigationStack {
        TransactionDetailView(transaction: $transaction)
    }
}
