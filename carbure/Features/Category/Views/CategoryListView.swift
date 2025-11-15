//
//  CategoryListView.swift
//  carbure
//
//  Created by Ludovic Toinel on 14/11/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

struct CategoryListView: View {
    
    // MARK: - Properties
    
    @Binding var transaction: Transaction
    @State var parentCategory: Int
    @StateObject private var categoryViewModel = CategoryViewModel()
    @StateObject private var transactionViewModel = TransactionViewModel()
    @Environment(\.dismiss) private var dismiss
    
    // MARK: - Constants
    
    private enum Typography {
        static let categoryLabel = Font.custom("Futura Bold", size: 13)
    }
    
    private enum Strings {
        static let detailPlaceholder = "Select a category"
    }
    
    // MARK: - Computed Properties
    
    private var filteredCategories: [Category] {
        categoryViewModel.categories.filter { $0.parent_category == parentCategory }
    }
    
    // MARK: - Body
    
    var body: some View {
        NavigationSplitView {
            categoryList
                .task {
                    await categoryViewModel.loadCategories()
                }
        } detail: {
            detailPlaceholder
                .frame(maxHeight: .infinity, alignment: .top)
        }
    }
    
    // MARK: - View Components
    
    private var categoryList: some View {
        List(filteredCategories) { category in
            categoryButton(for: category)
        }
    }
    
    private var detailPlaceholder: some View {
        Text(Strings.detailPlaceholder)
            .foregroundColor(.secondary)
    }
    
    private func categoryButton(for category: Category) -> some View {
        Button(action: { onCategorySelected(category) }) {
            Label(category.name, systemImage: category.displayIcon)
                .font(Typography.categoryLabel)
                .foregroundColor(categoryViewModel.swiftUIColor(for: category))
        }
        .accessibilityLabel(category.name)
        .accessibilityHint(categoryViewModel.hasChildren(category) ? "Shows subcategories" : "Selects this category")
    }
    
    // MARK: - Actions
    
    private func onCategorySelected(_ category: Category) {
        if categoryViewModel.hasChildren(category) {
            // The category has children, display them
            parentCategory = category.id
        } else {
            // No children, update the category
            Task {
                await transactionViewModel.updateCategory(for: transaction, categoryId: category.id)
                dismiss()
            }
        }
    }
}

// MARK: - Preview

#Preview {
    @Previewable @State var transaction = Transaction(
        id: 1,
        date: "2023-11-14",
        rdate: "2023-11-14",
        type: 0,
        label: "Test",
        category: 0,
        amount: 10.0,
        card: "Test",
        pointed: 0
    )
    
    CategoryListView(transaction: $transaction, parentCategory: 0)
}
