//
//  TransactionDetailView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//  Modernized: February 2026
//

import SwiftUI
import AudioToolbox

struct TransactionDetailView: View {
    // MARK: - Properties
    /// Transaction handed over by the presenting list: identifies which one to show.
    private let selectedTransaction: Transaction
    @EnvironmentObject private var transactionViewModel: TransactionViewModel
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var userAccess = UserAccess.shared
    @Environment(\.tabBarClearance) private var tabBarClearance
    /// Refusal of the last pointing, shown in an alert.
    @State private var actionError: Error?

    init(transaction: Transaction) {
        self.selectedTransaction = transaction
    }

    /// Live value for `selectedTransaction`. At the root of the iPad split view
    /// `dismiss` has nothing to pop, so after pointing or recategorizing the view
    /// stays on screen and must show the updated transaction.
    private var transaction: Transaction {
        transactionViewModel.transactions.first { $0.id == selectedTransaction.id } ?? selectedTransaction
    }

    // MARK: - Constants

    private enum Layout {
        static let iconSize: CGFloat = 36
        static let rowIconSize: CGFloat = 18
        static let buttonIconSize: CGFloat = 18
        static let iconContainerSize: CGFloat = 60
        static let iconCornerRadius: CGFloat = 16
        static let cardCornerRadius: CGFloat = 16
        static let cardPadding: CGFloat = 16
        static let cardSpacing: CGFloat = 10
        static let sectionSpacing: CGFloat = 12
        static let buttonCornerRadius: CGFloat = 12
        static let buttonHeight: CGFloat = 46
        static let horizontalPadding: CGFloat = 16
        static let backgroundTintOpacity: Double = 0.15
    }

    private enum Strings {
        static let categorizeButton = NSLocalizedString("Categorize", comment: "Categorize button title")
        static let pointButton = NSLocalizedString("Point", comment: "Point button title")
        static let descriptionTitle = NSLocalizedString("Description", comment: "Transaction detail row: bank label")
        static let dateTitle = NSLocalizedString("Date", comment: "Transaction detail row: date")
        static let cardTitle = NSLocalizedString("Card", comment: "Transaction detail row: payment card")
    }

    private enum Feedback {
        /// The system keyboard click.
        static let clickSound: SystemSoundID = 1104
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
        transaction.date
    }

    private var amountColor: Color {
        transaction.amount >= 0 ? .green : .primary
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: Layout.sectionSpacing) {
            categoryIconCard
            amountCard
            detailsCard
            Spacer()
            actionButtons
        }
        .padding(.horizontal, Layout.horizontalPadding)
        .padding(.top, Layout.sectionSpacing)
        .padding(.bottom, Layout.horizontalPadding + tabBarClearance)
        .background(backgroundGradient)
        .errorAlert($actionError)
    }

    // MARK: - View Components

    /// Tinted with the colour of the category, fading into the grouped background.
    private var backgroundGradient: some View {
        LinearGradient(
            colors: [categoryColor.opacity(Layout.backgroundTintOpacity), Color(.systemGroupedBackground)],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    // MARK: - Category Icon Card

    private var categoryIconCard: some View {
        VStack(spacing: 12) {
            // Icon with liquid glass effect
            ZStack {
                // Glass background
                RoundedRectangle(cornerRadius: Layout.iconCornerRadius)
                    .fill(
                        LinearGradient(
                            colors: [
                                categoryColor.opacity(0.8),
                                categoryColor.opacity(0.6)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                // Glass highlight
                RoundedRectangle(cornerRadius: Layout.iconCornerRadius)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.5),
                                Color.white.opacity(0.1),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .center
                        )
                    )

                // Glass border
                RoundedRectangle(cornerRadius: Layout.iconCornerRadius)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.6),
                                Color.white.opacity(0.2),
                                categoryColor.opacity(0.3)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )

                // Icon
                Image(systemName: categoryIcon)
                    .font(.system(size: Layout.iconSize, weight: .semibold))
                    .foregroundColor(.white)
            }
            .frame(width: Layout.iconContainerSize, height: Layout.iconContainerSize)
            .shadow(color: categoryColor.opacity(0.4), radius: 10, x: 0, y: 5)

            // Category name
            Text(category.name)
                .font(.headline)
                .foregroundColor(categoryColor)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(format: NSLocalizedString("Category: %@", comment: "Category accessibility format"), category.name))
    }

    // MARK: - Amount Card

    private var amountCard: some View {
        glassCard {
            Text(formattedAmount)
                .font(Typography.detailAmount)
                .foregroundColor(amountColor)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
        }
        .accessibilityLabel(String(format: NSLocalizedString("Amount: %@", comment: "Amount accessibility format"), formattedAmount))
    }

    // MARK: - Details Card

    private var detailsCard: some View {
        glassCard {
            VStack(spacing: Layout.cardSpacing) {
                detailRow(title: Strings.descriptionTitle, value: transaction.label, icon: "text.alignleft")
                Divider().opacity(0.3)
                detailRow(title: Strings.dateTitle, value: formattedDate, icon: "calendar")
                if !transaction.card.isEmpty {
                    Divider().opacity(0.3)
                    detailRow(title: Strings.cardTitle, value: transaction.card, icon: "creditcard")
                }
            }
        }
    }

    private func detailRow(title: String, value: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: Layout.rowIconSize))
                .foregroundColor(categoryColor)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.body)
                    .foregroundColor(.primary)
            }

            Spacer()
        }
    }

    // MARK: - Glass Card Helper

    private func glassCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(Layout.cardPadding)
            .background(
                ZStack {
                    // Base glass
                    RoundedRectangle(cornerRadius: Layout.cardCornerRadius)
                        .fill(.ultraThinMaterial)

                    // Glass gradient overlay
                    RoundedRectangle(cornerRadius: Layout.cardCornerRadius)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.3),
                                    Color.white.opacity(0.1),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    // Glass border
                    RoundedRectangle(cornerRadius: Layout.cardCornerRadius)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.5),
                                    Color.white.opacity(0.1),
                                    categoryColor.opacity(0.2)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.5
                        )
                }
            )
            .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 4)
    }

    // MARK: - Action Buttons

    /// The actions that write, replaced by a notice for a read-only member.
    @ViewBuilder
    private var actionButtons: some View {
        if userAccess.isReadOnly {
            ReadOnlyNotice()
        } else {
            HStack(spacing: Layout.cardSpacing) {
                categorizeButton
                pointButton
            }
        }
    }

    private var categorizeButton: some View {
        NavigationLink {
            CategoryListView(transaction: transaction, parentCategory: CategoryListView.rootLevel) {
                dismiss()
            }
            .environmentObject(transactionViewModel)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: Icons.categorize)
                    .font(.system(size: Layout.buttonIconSize, weight: .semibold))
                Text(Strings.categorizeButton)
                    .font(Typography.actionButton)
            }
            .frame(maxWidth: .infinity)
            .frame(height: Layout.buttonHeight)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: Layout.buttonCornerRadius)
                        .fill(
                            LinearGradient(
                                colors: [
                                    categoryColor.opacity(0.9),
                                    categoryColor.opacity(0.7)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    RoundedRectangle(cornerRadius: Layout.buttonCornerRadius)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.4),
                                    Color.white.opacity(0.1),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .center
                            )
                        )

                    RoundedRectangle(cornerRadius: Layout.buttonCornerRadius)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.5),
                                    Color.white.opacity(0.1)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
            )
            .foregroundColor(.white)
        }
        .shadow(color: categoryColor.opacity(0.3), radius: 8, x: 0, y: 4)
        .accessibilityLabel(Strings.categorizeButton)
        .accessibilityHint(NSLocalizedString("Change the transaction category", comment: "Change transaction category accessibility hint"))
    }

    private var pointButton: some View {
        Button(action: { pointTransaction() }) {
            HStack(spacing: 8) {
                Image(systemName: Icons.point)
                    .font(.system(size: Layout.buttonIconSize, weight: .semibold))
                Text(Strings.pointButton)
                    .font(Typography.actionButton)
            }
            .frame(maxWidth: .infinity)
            .frame(height: Layout.buttonHeight)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: Layout.buttonCornerRadius)
                        .fill(
                            LinearGradient(
                                colors: [
                                    (transaction.isPointed ? Color.gray : categoryColor).opacity(0.9),
                                    (transaction.isPointed ? Color.gray : categoryColor).opacity(0.7)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    RoundedRectangle(cornerRadius: Layout.buttonCornerRadius)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.4),
                                    Color.white.opacity(0.1),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .center
                            )
                        )

                    RoundedRectangle(cornerRadius: Layout.buttonCornerRadius)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.5),
                                    Color.white.opacity(0.1)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
            )
            .foregroundColor(.white)
        }
        .disabled(transaction.isPointed)
        .opacity(transaction.isPointed ? 0.6 : 1.0)
        .shadow(color: (transaction.isPointed ? Color.gray : categoryColor).opacity(0.3), radius: 8, x: 0, y: 4)
        .accessibilityLabel(Strings.pointButton)
        .accessibilityHint(transaction.isPointed ? NSLocalizedString("Transaction already pointed", comment: "Already pointed hint") : NSLocalizedString("Mark transaction as pointed", comment: "Mark pointed hint"))
    }

    // MARK: - Actions

    /// Point the transaction, and leave once the server accepted it.
    private func pointTransaction() {
        Task {
            do {
                try await transactionViewModel.pointTransaction(transaction)
                playSuccessFeedback()
                dismiss()
            } catch {
                actionError = error
            }
        }
    }

    private func playSuccessFeedback() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        AudioServicesPlaySystemSound(Feedback.clickSound)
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
