//
//  TransactionDetailView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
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
    @State private var isSaving = false
    /// Whether the category picker is shown; reset to close all its levels at once.
    @State private var isCategorizing = false
    /// Set once the new category is saved: back from the picker, the detail leaves too.
    @State private var leavesOnReturn = false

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
        static let iconContainerSize: CGFloat = 60
        static let iconCornerRadius: CGFloat = 16
        static let cardCornerRadius: CGFloat = 16
        static let cardPadding: CGFloat = 16
        static let cardSpacing: CGFloat = 10
        static let sectionSpacing: CGFloat = 12
        static let horizontalPadding: CGFloat = 16
        static let backgroundTintOpacity: Double = 0.15
        static let disabledOpacity: Double = 0.6
        static let iconShadowOpacity: Double = 0.4
        static let iconShadowRadius: CGFloat = 10
        static let iconShadowOffset: CGFloat = 5
        static let iconCardSpacing: CGFloat = 12
        static let iconCardVerticalPadding: CGFloat = 4
        static let amountVerticalPadding: CGFloat = 4
        static let dividerOpacity: Double = 0.3
        static let detailRowSpacing: CGFloat = 12
        static let detailRowIconWidth: CGFloat = 24
        static let detailRowTextSpacing: CGFloat = 2
        static let cardHighlightStrongOpacity: Double = 0.3
        static let cardHighlightSoftOpacity: Double = 0.1
        static let cardBorderStrongOpacity: Double = 0.5
        static let cardBorderSoftOpacity: Double = 0.1
        static let cardBorderTintOpacity: Double = 0.2
        static let cardBorderWidth: CGFloat = 0.5
        static let cardShadowOpacity: Double = 0.08
        static let cardShadowRadius: CGFloat = 10
        static let cardShadowYOffset: CGFloat = 4
    }

    private enum Strings {
        static let categorizeButton = NSLocalizedString("Categorize", comment: "Categorize button title")
        static let pointButton = NSLocalizedString("Point", comment: "Point button title")
        static let descriptionTitle = NSLocalizedString("Description", comment: "Transaction detail row: bank label")
        static let dateTitle = NSLocalizedString("Date", comment: "Transaction detail row: date")
        static let cardTitle = NSLocalizedString("Card", comment: "Transaction detail row: payment card")
        static let categorizeHint = NSLocalizedString("Change the transaction category", comment: "Change transaction category accessibility hint")
        static let pointHint = NSLocalizedString("Mark transaction as pointed", comment: "Mark pointed hint")
        static let alreadyPointedHint = NSLocalizedString("Transaction already pointed", comment: "Already pointed hint")
        static func categoryLabel(_ name: String) -> String {
            String(format: NSLocalizedString("Category: %@", comment: "Category accessibility format"), name)
        }
        static func amountLabel(_ amount: String) -> String {
            String(format: NSLocalizedString("Amount: %@", comment: "Amount accessibility format"), amount)
        }
    }

    private enum Feedback {
        /// The system keyboard click.
        static let clickSound: SystemSoundID = 1104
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
        .navigationDestination(isPresented: $isCategorizing) { categoryPicker }
        .onAppear(perform: leaveIfCategorized)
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
        VStack(spacing: Layout.iconCardSpacing) {
            CategoryIconTile(
                icon: categoryIcon,
                color: categoryColor,
                size: Layout.iconContainerSize,
                iconSize: Layout.iconSize,
                cornerRadius: Layout.iconCornerRadius,
                bordered: true
            )
            .shadow(color: categoryColor.opacity(Layout.iconShadowOpacity), radius: Layout.iconShadowRadius, x: 0, y: Layout.iconShadowOffset)

            // Category name
            Text(category.name)
                .font(Typography.headline)
                .foregroundColor(categoryColor)
        }
        .padding(.vertical, Layout.iconCardVerticalPadding)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Strings.categoryLabel(category.name))
    }

    // MARK: - Amount Card

    private var amountCard: some View {
        glassCard {
            Text(formattedAmount)
                .font(Typography.detailAmount)
                .foregroundColor(amountColor)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Layout.amountVerticalPadding)
        }
        .accessibilityLabel(Strings.amountLabel(formattedAmount))
    }

    // MARK: - Details Card

    private var detailsCard: some View {
        glassCard {
            VStack(spacing: Layout.cardSpacing) {
                detailRow(title: Strings.descriptionTitle, value: transaction.label, icon: "text.alignleft")
                Divider().opacity(Layout.dividerOpacity)
                detailRow(title: Strings.dateTitle, value: formattedDate, icon: "calendar")
                if !transaction.card.isEmpty {
                    Divider().opacity(Layout.dividerOpacity)
                    detailRow(title: Strings.cardTitle, value: transaction.card, icon: "creditcard")
                }
            }
        }
    }

    private func detailRow(title: String, value: String, icon: String) -> some View {
        HStack(spacing: Layout.detailRowSpacing) {
            Image(systemName: icon)
                .font(.system(size: Layout.rowIconSize))
                .foregroundColor(categoryColor)
                .frame(width: Layout.detailRowIconWidth)

            VStack(alignment: .leading, spacing: Layout.detailRowTextSpacing) {
                Text(title)
                    .font(Typography.caption)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(Typography.body)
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
                                    Color.white.opacity(Layout.cardHighlightStrongOpacity),
                                    Color.white.opacity(Layout.cardHighlightSoftOpacity),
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
                                    Color.white.opacity(Layout.cardBorderStrongOpacity),
                                    Color.white.opacity(Layout.cardBorderSoftOpacity),
                                    categoryColor.opacity(Layout.cardBorderTintOpacity)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: Layout.cardBorderWidth
                        )
                }
            )
            .shadow(color: Color.black.opacity(Layout.cardShadowOpacity), radius: Layout.cardShadowRadius, x: 0, y: Layout.cardShadowYOffset)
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
        Button { isCategorizing = true } label: {
            Label(Strings.categorizeButton, systemImage: SystemImage.categorize)
        }
        .buttonStyle(.glassAction(tint: categoryColor))
        .accessibilityLabel(Strings.categorizeButton)
        .accessibilityHint(Strings.categorizeHint)
    }

    /// The top level of the picker; whatever level saves the category closes the
    /// whole picker, then leaves the transaction once shown again: SwiftUI drops a
    /// `dismiss` made in the same update as the pop of the picker.
    private var categoryPicker: some View {
        CategoryListView(transaction: transaction, parentCategory: CategoryListView.rootLevel) {
            leavesOnReturn = true
            isCategorizing = false
        }
    }

    private var pointButton: some View {
        Button(action: pointTransaction) {
            Label(Strings.pointButton, systemImage: SystemImage.point)
        }
        .buttonStyle(.glassAction(tint: transaction.isPointed ? .gray : categoryColor))
        .disabled(transaction.isPointed || isSaving)
        .opacity(transaction.isPointed ? Layout.disabledOpacity : 1)
        .accessibilityLabel(Strings.pointButton)
        .accessibilityHint(transaction.isPointed ? Strings.alreadyPointedHint : Strings.pointHint)
    }

    // MARK: - Actions

    /// Back from the picker with a new category saved, leave the transaction.
    private func leaveIfCategorized() {
        guard leavesOnReturn else { return }
        leavesOnReturn = false
        dismiss()
    }

    /// Point the transaction, and leave once the server accepted it.
    private func pointTransaction() {
        isSaving = true
        Task {
            defer { isSaving = false }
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
