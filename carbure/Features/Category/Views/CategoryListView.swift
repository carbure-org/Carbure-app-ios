//
//  CategoryListView.swift
//  carbure
//
//  Created by Ludovic Toinel on 14/11/2023.
//

import SwiftUI
import AudioToolbox

/// Category picker recategorizing a transaction.
///
/// One level of the category tree per screen: a category with sub-categories opens
/// them on a new screen (Back returns to its level), where the category itself can be
/// picked too.
struct CategoryListView: View {

    // MARK: - Properties

    let transaction: Transaction
    /// Category whose children are listed; `rootLevel` for the top-level categories.
    let parentCategory: Int
    /// Leaves the transaction once its new category is saved.
    let onComplete: () -> Void

    @EnvironmentObject private var transactionViewModel: TransactionViewModel
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
    @Environment(\.dismiss) private var dismiss

    /// Refusal of the last recategorization, shown in an alert.
    @State private var actionError: Error?
    @State private var isSaving = false

    // MARK: - Constants

    static let rootLevel = 0

    private enum Strings {
        static let emptyState = NSLocalizedString("No categories", comment: "Empty state when there are no categories")
        static let showsChildren = NSLocalizedString("Shows subcategories", comment: "Accessibility hint when category has children")
        static let selects = NSLocalizedString("Selects this category", comment: "Accessibility hint when selecting a category")
    }

    private enum Feedback {
        /// The system keyboard click.
        static let clickSound: SystemSoundID = 1104
    }

    // MARK: - Computed Properties

    private var categories: [Category] {
        categoryViewModel.categories
            .filter { $0.parent_category == parentCategory }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// The category whose children are listed, itself selectable; `nil` at the top level.
    private var parent: Category? {
        parentCategory == Self.rootLevel ? nil : categoryViewModel.category(for: parentCategory)
    }

    /// Called once the category is saved: the top level pops the whole picker, the
    /// deeper levels hand over to it.
    private var finish: () -> Void {
        guard parent == nil else { return onComplete }
        return { [dismiss, onComplete] in
            dismiss()
            onComplete()
        }
    }

    // MARK: - Body

    var body: some View {
        Group {
            if categories.isEmpty && parent == nil {
                emptyStateView
            } else {
                categoryList
            }
        }
        .navigationTitle(parent?.name ?? "")
        .disabled(isSaving)
        .errorAlert($actionError)
    }

    // MARK: - View Components

    private var categoryList: some View {
        List {
            if let parent {
                selectButton(for: parent)
            }
            ForEach(categories) { category in
                if categoryViewModel.hasChildren(category) {
                    childrenLink(for: category)
                } else {
                    selectButton(for: category)
                }
            }
        }
    }

    private var emptyStateView: some View {
        Text(Strings.emptyState)
            .foregroundColor(.secondary)
            .padding()
    }

    private func label(for category: Category) -> some View {
        Label(category.name, systemImage: category.displayIcon)
            .font(Typography.categoryLabel)
            .foregroundColor(categoryViewModel.swiftUIColor(for: category))
    }

    private func selectButton(for category: Category) -> some View {
        Button { select(category) } label: { label(for: category) }
            .accessibilityLabel(category.name)
            .accessibilityHint(Strings.selects)
    }

    private func childrenLink(for category: Category) -> some View {
        NavigationLink {
            CategoryListView(transaction: transaction, parentCategory: category.id, onComplete: finish)
        } label: {
            label(for: category)
        }
        .accessibilityLabel(category.name)
        .accessibilityHint(Strings.showsChildren)
    }

    // MARK: - Actions

    /// Save the new category, and leave once the server accepted it.
    private func select(_ category: Category) {
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                try await transactionViewModel.updateCategory(for: transaction, categoryId: category.id)
                playSuccessFeedback()
                finish()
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

#Preview("Root Categories") {
    let transaction = Transaction(
        id: 1, date: "2025-11-14", rdate: "2025-11-14", type: 0, label: "Test",
        category: 0, amount: 10.0, card: "Test", pointed: 0
    )
    NavigationStack {
        CategoryListView(transaction: transaction, parentCategory: CategoryListView.rootLevel) {}
    }
    .environmentObject(TransactionViewModel())
    .environmentObject(CategoryViewModel())
}
