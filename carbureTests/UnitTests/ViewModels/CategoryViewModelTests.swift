//
//  CategoryViewModelTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import XCTest
import SwiftUI
@testable import carbure

/// `SwiftUI` also exports a `Category` type, so disambiguate in favour of the app model.
private typealias Category = carbure.Category

@MainActor
final class CategoryViewModelTests: XCTestCase {
    
    // MARK: - Properties
    
    var sut: CategoryViewModel!
    
    // MARK: - Setup & Teardown
    
    override func setUp() async throws {
        try await super.setUp()
        sut = CategoryViewModel()
    }
    
    override func tearDown() async throws {
        sut = nil
        try await super.tearDown()
    }
    
    // MARK: - Mock Data
    
    private func mockCategory(
        id: Int = 1,
        name: String = "Food",
        parentCategory: Int = 0,
        type: String = "DEBIT",
        icon: String = "fork.knife",
        color: String = "#FF5733"
    ) -> Category {
        Category(
            id: id,
            name: name,
            parent_category: parentCategory,
            type: type,
            icon: icon,
            color: color
        )
    }
    
    // MARK: - Initialization Tests
    
    func testInit_SetsDefaultValues() {
        // Then
        XCTAssertEqual(sut.categories.count, 0)
        XCTAssertFalse(sut.isLoading)
        XCTAssertNil(sut.error)
    }
    
    // MARK: - State Tests
    
    func testIsLoading_InitialState_IsFalse() {
        // Then
        XCTAssertFalse(sut.isLoading)
    }
    
    func testError_InitialState_IsNil() {
        // Then
        XCTAssertNil(sut.error)
    }
    
    // MARK: - SwiftUI Color Tests
    
    func testSwiftUIColor_ForCategory_ReturnsColor() {
        // Given
        let category = mockCategory(color: "#FF5733")
        
        // When
        let color = sut.swiftUIColor(for: category)
        
        // Then
        XCTAssertNotNil(color)
    }
    
    // MARK: - Category Hierarchy Tests (Model)
    
    func testHasChildren_RequiresDataManager() {
        // Note: Ce test nécessite des données mockées dans le dataManager
        // Pour l'instant on vérifie que la méthode existe et ne crash pas
        
        // Given
        let category = mockCategory()
        
        // When
        let result = sut.hasChildren(category)
        
        // Then
        XCTAssertFalse(result) // Pas d'enfants car pas de données
    }
    
    func testChildren_WithNoData_ReturnsEmpty() {
        // Given
        let category = mockCategory()
        
        // When
        let children = sut.children(of: category)
        
        // Then
        XCTAssertEqual(children.count, 0)
    }
    
    func testRootCategories_WithNoData_ReturnsEmpty() {
        // When
        let roots = sut.rootCategories()
        
        // Then
        XCTAssertEqual(roots.count, 0)
    }
}

// MARK: - Category Model Tests

final class CategoryModelTests: XCTestCase {
    
    func testIsRoot_WithParentCategoryZero_ReturnsTrue() {
        // Given
        let category = Category(
            id: 1,
            name: "Food",
            parent_category: 0,
            type: "DEBIT",
            icon: "fork.knife",
            color: "#FF5733"
        )
        
        // When/Then
        XCTAssertTrue(category.isRoot)
    }
    
    func testIsRoot_WithParentCategoryNonZero_ReturnsFalse() {
        // Given
        let category = Category(
            id: 2,
            name: "Groceries",
            parent_category: 1,
            type: "DEBIT",
            icon: "cart",
            color: "#FF5733"
        )
        
        // When/Then
        XCTAssertFalse(category.isRoot)
    }
    
    func testDisplayIcon_WithIcon_ReturnsIcon() {
        // Given
        let category = Category(
            id: 1,
            name: "Food",
            parent_category: 0,
            type: "DEBIT",
            icon: "fork.knife",
            color: "#FF5733"
        )
        
        // When/Then
        XCTAssertEqual(category.displayIcon, "fork.knife")
    }
    
    func testDisplayIcon_WithEmptyIcon_ReturnsDefaultStar() {
        // Given
        let category = Category(
            id: 1,
            name: "Food",
            parent_category: 0,
            type: "DEBIT",
            icon: "",
            color: "#FF5733"
        )
        
        // When/Then
        XCTAssertEqual(category.displayIcon, "star")
    }
    
    func testCategoryEquality_WithSameId_ReturnsTrue() {
        // Given
        let category1 = Category(
            id: 1,
            name: "Food",
            parent_category: 0,
            type: "DEBIT",
            icon: "fork.knife",
            color: "#FF5733"
        )
        let category2 = Category(
            id: 1,
            name: "Food",
            parent_category: 0,
            type: "DEBIT",
            icon: "fork.knife",
            color: "#FF5733"
        )
        
        // When/Then
        XCTAssertEqual(category1, category2)
    }
    
    func testCategoryHashable_CanBeUsedInSet() {
        // Given
        let category1 = Category(
            id: 1,
            name: "Food",
            parent_category: 0,
            type: "DEBIT",
            icon: "fork.knife",
            color: "#FF5733"
        )
        let category2 = Category(
            id: 2,
            name: "Transport",
            parent_category: 0,
            type: "DEBIT",
            icon: "car",
            color: "#3366FF"
        )
        
        // When
        var set = Set<Category>()
        set.insert(category1)
        set.insert(category2)
        
        // Then
        XCTAssertEqual(set.count, 2)
    }
    
    func testCategoryCodable_CanBeEncoded() throws {
        // Given
        let category = Category(
            id: 1,
            name: "Food",
            parent_category: 0,
            type: "DEBIT",
            icon: "fork.knife",
            color: "#FF5733"
        )
        
        // When
        let encoder = JSONEncoder()
        let data = try encoder.encode(category)
        
        // Then
        XCTAssertGreaterThan(data.count, 0)
    }
    
    func testCategoryCodable_CanBeDecoded() throws {
        // Given
        let json = """
        {
            "id": 1,
            "name": "Food",
            "parent_category": 0,
            "type": "DEBIT",
            "icon": "fork.knife",
            "color": "#FF5733"
        }
        """
        let data = json.data(using: .utf8)!
        
        // When
        let decoder = JSONDecoder()
        let category = try decoder.decode(Category.self, from: data)
        
        // Then
        XCTAssertEqual(category.id, 1)
        XCTAssertEqual(category.name, "Food")
        XCTAssertEqual(category.parent_category, 0)
        XCTAssertEqual(category.type, "DEBIT")
        XCTAssertEqual(category.icon, "fork.knife")
        XCTAssertEqual(category.color, "#FF5733")
    }
}
