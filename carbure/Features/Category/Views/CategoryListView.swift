//
//  CategoryListView.swift
//  carbure
//
//  Created by Ludovic Toinel on 14/11/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI
import AudioToolbox

/// Vue de sélection de catégorie utilisée pour recatégoriser une transaction.
///
/// Responsibilities:
/// - Afficher l'arbre de catégories (navigation parent/enfant).
/// - Appliquer la catégorie sélectionnée à la transaction par callback.
struct CategoryListView: View {
    // MARK: - Properties
    let transaction: Transaction
    @State var parentCategory: Int
    var onComplete: (() -> Void)?
    @EnvironmentObject private var transactionViewModel: TransactionViewModel
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
    @Environment(\.dismiss) private var dismiss
    
    // MARK: - Constants
    
    private enum Layout {
        static let listSpacing: CGFloat = 0
    }
    
    // Typography tokens are centralized in Shared/Components/Typography.swift
    
    private enum Strings {
        static let detailPlaceholder = NSLocalizedString("Select a category", comment: "Detail placeholder when no category selected")
        static let emptyState = NSLocalizedString("No categories", comment: "Empty state when there are no categories")
    }
    
    // MARK: - Computed Properties
    
    private var filteredCategories: [Category] {
        categoryViewModel.categories
            .filter { $0.parent_category == parentCategory }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
    
    private var isEmpty: Bool {
        filteredCategories.isEmpty
    }
    
    // MARK: - Body
    
    var body: some View {
        NavigationSplitView {
            listSection
        } detail: {
            detailPlaceholder
                .frame(maxHeight: .infinity, alignment: .top)
        }
    }
    
    // MARK: - View Components
    
    @ViewBuilder private var listSection: some View {
        if isEmpty {
            emptyStateView
        } else {
            List(filteredCategories) { category in
                categoryButton(for: category)
            }
        }
    }
    
    private var detailPlaceholder: some View {
        Text(Strings.detailPlaceholder)
            .foregroundColor(.secondary)
            .accessibilityLabel(Strings.detailPlaceholder)
    }
    
    private var emptyStateView: some View {
        Text(Strings.emptyState)
            .foregroundColor(.secondary)
            .padding()
            .accessibilityLabel(Strings.emptyState)
    }
    
    private func categoryButton(for category: Category) -> some View {
        Button(action: { onCategorySelected(category) }) {
            Label(category.name, systemImage: category.displayIcon)
                .font(Typography.categoryLabel)
                .foregroundColor(categoryViewModel.swiftUIColor(for: category))
        }
        .accessibilityLabel(category.name)
        .accessibilityHint(categoryViewModel.hasChildren(category) ? NSLocalizedString("Shows subcategories", comment: "Accessibility hint when category has children") : NSLocalizedString("Selects this category", comment: "Accessibility hint when selecting a category"))
    }
    
    // MARK: - Actions
    
    private func onCategorySelected(_ category: Category) {
        if categoryViewModel.hasChildren(category) {
            parentCategory = category.id
        } else {
            Task {
                await transactionViewModel.updateCategory(for: transaction, categoryId: category.id)
                playSuccessFeedback()
                dismiss()
                // Call completion to dismiss parent view (TransactionDetailView)
                onComplete?()
            }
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

#Preview("Root Categories") {
    @Previewable @State var transaction = Transaction(
        id: 1,
        date: "2025-11-14",
        rdate: "2025-11-14",
        type: 0,
        label: "Test",
        category: 0,
        amount: 10.0,
        card: "Test",
        pointed: 0
    )
    
    CategoryListView(transaction: transaction, parentCategory: 0)
        .environmentObject(TransactionViewModel())
        .environmentObject(CategoryViewModel())
}
