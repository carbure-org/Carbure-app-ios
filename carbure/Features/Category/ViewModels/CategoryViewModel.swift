//
//  CategoryViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI
import Combine

// MARK: - Category ViewModel

/// Categories of the household: their loading, lookup and colour.
@MainActor
final class CategoryViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published private(set) var categories: [Category] = []
    @Published private(set) var isLoading = false
    /// Error of the last load.
    @Published private(set) var error: Error?

    // MARK: - Properties

    private let dataManager: CarbureDataManager
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    /// - Parameter dataManager: The shared data in the app, another one in the tests.
    init(dataManager: CarbureDataManager = .shared) {
        self.dataManager = dataManager
        dataManager.$categories
            .sink { [weak self] in self?.categories = $0 }
            .store(in: &cancellables)
    }

    // MARK: - Loading

    func loadCategories() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await dataManager.loadCategories()
            error = nil
        } catch where !error.isCancellation {
            self.error = error
        } catch {}
    }

    // MARK: - Lookups

    /// The category of `id`, or a placeholder for one the app does not know.
    func category(for id: Int) -> Category {
        dataManager.category(for: id)
    }

    /// Colour of a category: a sub-category takes the colour of its parent.
    func swiftUIColor(for category: Category) -> Color {
        let colorName = category.isRoot ? category.color : self.category(for: category.parent_category).color
        return Color(uiColor: UIColor.getCustomColor(color: colorName))
    }

    func hasChildren(_ category: Category) -> Bool {
        categories.contains { $0.parent_category == category.id }
    }
}
