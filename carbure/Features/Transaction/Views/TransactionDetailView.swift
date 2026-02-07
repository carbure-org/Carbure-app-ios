//
//  TransactionDetailView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI
import AudioToolbox

struct TransactionDetailView: View {
    // MARK: - Properties
    let transaction: Transaction
    @EnvironmentObject private var transactionViewModel: TransactionViewModel
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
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
    
    private enum Strings {
        static let backLabel = NSLocalizedString("Back", comment: "Back button label")
        static let backHint = NSLocalizedString("Returns to previous screen", comment: "Back button accessibility hint")
        static let categorizeButton = NSLocalizedString("Categorize", comment: "Categorize button title")
        static let pointButton = NSLocalizedString("Point", comment: "Point button title")
    }
    
    private enum Icons {
        static let categorize = "rectangle.stack.fill"
        static let point = "checkmark.square.fill"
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
            backgroundGradient.opacity(Layout.gradientOpacity)
            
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
        .accessibilityLabel(String(format: NSLocalizedString("Category: %@", comment: "Category accessibility format"), category.name))
    }
    
    private var amountView: some View {
        Text(formattedAmount)
            .font(Typography.amount)
            .padding(Layout.standardPadding)
            .accessibilityLabel(String(format: NSLocalizedString("Amount: %@", comment: "Amount accessibility format"), formattedAmount))
    }
    
    private var labelView: some View {
        GeometryReader { geometry in
            Text(transaction.label)
                .font(Typography.label)
                .foregroundColor(.primary)
                .frame(width: geometry.size.width * 0.8)
                .modifier(LiquidGlassModifier(baseColor: categoryColor))
                .frame(width: geometry.size.width, alignment: .center)
                .accessibilityLabel(String(format: NSLocalizedString("Description: %@", comment: "Description accessibility format"), transaction.label))
        }
        .frame(height: 60)
    }
    
    private var dateView: some View {
        Text(formattedDate)
            .font(Typography.detail)
            .padding(Layout.standardPadding)
            .accessibilityLabel(String(format: NSLocalizedString("Date: %@", comment: "Date accessibility format"), formattedDate))
    }
    private var cardView: some View {
        Text(transaction.card)
            .font(Typography.detail)
            .padding(Layout.standardPadding)
            .accessibilityLabel(String(format: NSLocalizedString("Card: %@", comment: "Card accessibility format"), transaction.card))
    }
    
    private var actionButtons: some View {
        HStack {
            categorizeButton
            pointButton
        }
    }
    
    private var categorizeButton: some View {
        NavigationLink {
            CategoryListView(transaction: transaction, parentCategory: 0)
                .environmentObject(transactionViewModel)
        } label: {
            HStack {
                Image(systemName: Icons.categorize)
                Text(Strings.categorizeButton)
            }
            .frame(maxWidth: .infinity)
            .padding(Layout.buttonPadding)
        }
        .padding(Layout.labelPadding)
        .tint(categoryColor)
        .buttonStyle(.borderedProminent)
        .accessibilityLabel(Strings.categorizeButton)
        .accessibilityHint(NSLocalizedString("Change the transaction category", comment: "Change transaction category accessibility hint"))
    }
    
    private var pointButton: some View {
        Button(action: { pointTransaction() }) {
            HStack {
                Image(systemName: Icons.point)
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
        .accessibilityHint(transaction.isPointed ? NSLocalizedString("Transaction already pointed", comment: "Already pointed hint") : NSLocalizedString("Mark transaction as pointed", comment: "Mark pointed hint"))
    }
    
    // MARK: - Actions

    private func pointTransaction() {
        Task {
            await transactionViewModel.pointTransaction(transaction)
            playSuccessFeedback()
            dismiss()
        }
    }

    private func playSuccessFeedback() {
        // Haptic feedback
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)

        // System sound (keyboard click / tock sound)
        AudioServicesPlaySystemSound(1104)
    }
}

// MARK: - Preview

#Preview("Debit Transaction") {
    let transaction = Transaction(id: 1, date: "2025-11-14", rdate: "2025-11-14", type: 0, label: "Supermarket Shopping", category: 1, amount: -85.50, card: "Visa *1234", pointed: 0)
    NavigationStack { TransactionDetailView(transaction: transaction).environmentObject(TransactionViewModel()).environmentObject(CategoryViewModel()) }
}

#Preview("Pointed Transaction") {
    let transaction = Transaction(id: 2, date: "2025-11-13", rdate: "2025-11-13", type: 0, label: "Restaurant Dinner", category: 2, amount: -45.00, card: "Mastercard *5678", pointed: 1)
    NavigationStack { TransactionDetailView(transaction: transaction).environmentObject(TransactionViewModel()).environmentObject(CategoryViewModel()) }
}
