//
//  CategoryViewModelTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import SwiftUI
import Testing
@testable import carbure

/// `SwiftUI` also exports a `Category` type, so disambiguate in favour of the app model.
private typealias Category = carbure.Category

/// The categories of the household, against a stubbed server.
@MainActor
@Suite("Category ViewModel")
struct CategoryViewModelTests {

    // MARK: - Properties

    private let server = StubServer()
    private let manager: CarbureDataManager
    private let viewModel: CategoryViewModel

    // MARK: - Initialization

    init() {
        manager = CarbureDataManager(networkService: CarbureNetworkService(session: server.session))
        viewModel = CategoryViewModel(dataManager: manager)
    }

    // MARK: - Helpers

    /// The colour in light mode: the category colours adapt to the appearance.
    private func resolved(_ color: Color) -> UIColor {
        UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
    }

    // MARK: - Tests

    @Test("Loaded categories are published, with their tree")
    func loadCategories() async throws {
        server.on("GET", ApiFixtures.Path.categories, json: ApiFixtures.categories)

        await viewModel.loadCategories()

        #expect(viewModel.categories.map(\.id) == [10, 11, 20])
        #expect(viewModel.hasChildren(viewModel.category(for: 10)))
        #expect(!viewModel.hasChildren(viewModel.category(for: 11)))
        #expect(viewModel.error == nil)
    }

    @Test("A sub-category takes the colour of its parent")
    func parentColour() async {
        server.on("GET", ApiFixtures.Path.categories, json: ApiFixtures.categories)
        await viewModel.loadCategories()

        let child = resolved(viewModel.swiftUIColor(for: viewModel.category(for: 11)))

        #expect(child == resolved(viewModel.swiftUIColor(for: viewModel.category(for: 10))))
        #expect(child != resolved(viewModel.swiftUIColor(for: viewModel.category(for: 20))))
    }

    @Test("The categories of an ended session are forgotten")
    func reset() async {
        server.on("GET", ApiFixtures.Path.categories, json: ApiFixtures.categories)
        await viewModel.loadCategories()

        manager.reset()

        #expect(viewModel.categories.isEmpty)
        #expect(viewModel.category(for: 10).id == 0)
    }

    @Test("A failed load is kept by the ViewModel")
    func loadError() async {
        server.on("GET", ApiFixtures.Path.categories, status: 500, json: ApiFixtures.serverFailure)

        await viewModel.loadCategories()

        #expect(viewModel.error is ServerError)
        #expect(!viewModel.isLoading)
    }
}

// MARK: - Category Model Tests

@Suite("Category model")
struct CategoryModelTests {

    private func category(parent: Int = 0, icon: String = "fork.knife") -> Category {
        Category(id: 1, name: "Food", parent_category: parent, type: "DEBIT", icon: icon, color: "#FF5733")
    }

    @Test("A category without parent is a root")
    func isRoot() {
        #expect(category(parent: 0).isRoot)
        #expect(!category(parent: 1).isRoot)
    }

    @Test("A category without icon shows a star")
    func displayIcon() {
        #expect(category(icon: "fork.knife").displayIcon == "fork.knife")
        #expect(category(icon: "").displayIcon == "star")
    }

    @Test("A category of the API is decoded, a null parent meaning a root")
    func decoding() throws {
        let json = ##"{"id":1,"name":"Food","parent_category":null,"type":"DEBIT","icon":"fork.knife","color":"#FF5733"}"##

        let decoded = try JSONDecoder().decode(Category.self, from: Data(json.utf8))

        #expect(decoded.name == "Food")
        #expect(decoded.isRoot)
    }
}
