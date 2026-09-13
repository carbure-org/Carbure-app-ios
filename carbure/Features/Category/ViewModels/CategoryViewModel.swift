//
//  CategoryViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation
import SwiftUI
import Combine

// MARK: - Category ViewModel

/// ViewModel for Category-related operations
@MainActor
final class CategoryViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published private(set) var categories: [Category] = []
    @Published private(set) var isLoading = false
    @Published private(set) var error: Error?

    // MARK: - Properties

    private let dataManager = CarbureDataManager.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    
    init() {
        // Observe data manager categories
        setupObservers()
    }
    
    // MARK: - Public Methods
    
    /// Load categories from server
    func loadCategories() async {
        isLoading = true
        error = nil
        await dataManager.loadCategories()
        categories = dataManager.categories
        error = dataManager.error
        isLoading = false
    }
    
    /// Get category by ID with fallback
    func category(for id: Int) -> Category {
        dataManager.category(for: id)
    }
    
    /// Get UIColor for a category
    func color(for category: Category) -> UIColor {
        let colorString = category.isRoot ? category.color : self.category(for: category.parent_category).color
        return UIColor.getCustomColor(color: colorString)
    }
    
    /// Get Color (SwiftUI) for a category
    func swiftUIColor(for category: Category) -> Color {
        Color(uiColor: color(for: category))
    }
    
    /// Check if category has children
    func hasChildren(_ category: Category) -> Bool {
        categories.contains { $0.parent_category == category.id }
    }
    
    /// Get children categories
    func children(of category: Category) -> [Category] {
        categories.filter { $0.parent_category == category.id }
    }
    
    /// Get root categories
    func rootCategories() -> [Category] {
        categories.filter { $0.isRoot }
    }
    
    /// Get categories by type (DEBIT/CREDIT)
    func categories(ofType type: String) -> [Category] {
        categories.filter { $0.type == type }
            .sorted { $0.name < $1.name }
    }
    
    /// Get all categories sorted by type, then by name.
    ///
    /// Both criteria live in one comparator on purpose: Swift's sort is not stable,
    /// so chaining two `sorted` calls would not reliably preserve the name ordering.
    func sortedCategories() -> [Category] {
        categories.sorted { lhs, rhs in
            lhs.type == rhs.type ? lhs.name < rhs.name : lhs.type < rhs.type
        }
    }
    
    // MARK: - Private Methods

    private func setupObservers() {
        // Initial sync with data manager
        categories = dataManager.categories

        // Subscribe to dataManager changes
        dataManager.$categories
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newCategories in
                self?.categories = newCategories
            }
            .store(in: &cancellables)
    }
}
