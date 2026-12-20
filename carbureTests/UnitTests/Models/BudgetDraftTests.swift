//
//  BudgetDraftTests.swift
//  carbureTests
//

import Foundation
import Testing
@testable import carbure

/// What the budget editor shows and saves.
@MainActor
@Suite("Budget draft")
struct BudgetDraftTests {

    // MARK: - Helpers

    private func budget(
        _ amount: Double,
        mode: String = "own",
        children: Int = 0,
        childrenBudget: Double = 0,
        note: String? = nil
    ) -> Budget {
        Budget(
            id: 1, name: "Groceries", budget: amount, consummed: 0, progress: 0,
            budget_mode: mode, children: children, children_budget: childrenBudget, note: note
        )
    }

    private var sum: Budget { budget(500, mode: "children", children: 2, childrenBudget: 500) }

    // MARK: - Amount

    @Test("The server tells how the budget is computed, and its note")
    func decoding() throws {
        let json = """
        {"id": 1, "name": "Food", "budget": 500, "consummed": 0, "progress": 0,
         "budget_mode": "children", "children": 2, "children_budget": 500, "note": "canteen"}
        """
        let decoded = try JSONDecoder().decode(Budget.self, from: Data(json.utf8))

        #expect(decoded.isSumOfChildren)
        #expect(decoded.children == 2)
        #expect(decoded.children_budget == 500)
        #expect(decoded.note == "canteen")
        #expect(!budget(500).isSumOfChildren)
    }

    @Test("A sum is marked")
    func displayedAmount() {
        #expect(BudgetViewModel.displayedAmount(of: sum) { String(Int($0)) } == "Σ 500")
        #expect(BudgetViewModel.displayedAmount(of: budget(80)) { String(Int($0)) } == "80")
    }

    @Test("The sum of the sub-categories is preselected, and saved as no amount")
    func sumOfChildren() {
        var draft = BudgetDraft(budget: sum)
        #expect(draft.hasSubcategories)
        #expect(draft.isWithoutAmount)
        #expect(draft.amount == 0)

        draft.isWithoutAmount = false
        #expect(draft.amount == nil, "No amount typed yet")
        #expect(!draft.isAmountInvalid)
        draft.amountText = "450"
        #expect(draft.amount == 450)
    }

    @Test("An amount of its own is preselected, and can go back to the sum or to none")
    func ownAmount() {
        var draft = BudgetDraft(budget: budget(300, children: 2, childrenBudget: 500))
        #expect(!draft.isWithoutAmount)
        #expect(draft.amountText == "300")

        draft.isWithoutAmount = true
        #expect(draft.amount == 0)
    }

    @Test("An amount left as it is keeps its cents")
    func cents() {
        var draft = BudgetDraft(budget: budget(12.5))
        #expect(draft.amountText == "13")
        #expect(draft.amount == 12.5)

        draft.amountText = "14"
        #expect(draft.amount == 14)
    }

    @Test("Only a positive whole number is an amount", arguments: ["0", "-5", "12.5", "abc"])
    func invalidAmount(text: String) {
        var draft = BudgetDraft(budget: budget(0))
        draft.amountText = text

        #expect(draft.amount == nil)
        #expect(draft.isAmountInvalid)
    }

    // MARK: - Note

    @Test("The note is saved only when it changed, empty to remove it")
    func note() {
        var draft = BudgetDraft(budget: budget(80, note: "canteen"))
        #expect(draft.changedNote == nil)

        draft.note = " canteen "
        #expect(draft.changedNote == nil)
        draft.note = " "
        #expect(draft.changedNote?.isEmpty == true)
        draft.note = "holiday club"
        #expect(draft.changedNote == "holiday club")
        #expect(BudgetDraft(budget: budget(80)).changedNote == nil)
    }

    @Test("The note stops at the length the server accepts")
    func noteLength() {
        var draft = BudgetDraft(budget: budget(80))
        draft.note = String(repeating: "a", count: BudgetDraft.noteLength + 1)

        #expect(draft.note.count == BudgetDraft.noteLength)
    }
}
