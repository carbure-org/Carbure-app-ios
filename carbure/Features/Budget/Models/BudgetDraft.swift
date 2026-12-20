//
//  BudgetDraft.swift
//  carbure
//

import Foundation

/// What the editor of `budget` holds, and what it saves.
struct BudgetDraft {

    // MARK: - Constants

    /// Longest note the server accepts.
    static let noteLength = 200

    // MARK: - Properties

    let budget: Budget
    /// No amount of its own: the sum of the sub-categories for a parent category, no budget
    /// for another one.
    var isWithoutAmount: Bool
    var amountText: String
    var note: String {
        didSet {
            // The server counts the Unicode characters, several in some emojis
            if note.unicodeScalars.count > Self.noteLength {
                note = String(String.UnicodeScalarView(note.unicodeScalars.prefix(Self.noteLength)))
            }
        }
    }

    // MARK: - Initialization

    /// The editor opens on what the budget is now; a budget without an amount of its own has
    /// none to show.
    init(budget: Budget) {
        self.budget = budget
        isWithoutAmount = budget.isSumOfChildren
        amountText = Self.initialAmount(of: budget)
        note = budget.note ?? ""
    }

    // MARK: - Computed Properties

    var hasSubcategories: Bool {
        (budget.children ?? 0) > 0
    }

    /// The amount to save, 0 for none of its own, nil while the text is no valid amount. An
    /// amount left as it is keeps its cents, which the editor does not show.
    var amount: Double? {
        if isWithoutAmount { return 0 }
        if amountText.isEmpty { return nil }
        if amountText == Self.initialAmount(of: budget) { return budget.budget }
        guard let value = Int(amountText), value > 0 else { return nil }
        return Double(value)
    }

    /// Whether the text typed is refused, which an empty field is not yet.
    var isAmountInvalid: Bool {
        !amountText.isEmpty && amount == nil
    }

    /// The note to save, empty to remove it, nil when it did not change.
    var changedNote: String? {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed == budget.note ?? "" ? nil : trimmed
    }

    // MARK: - Private Methods

    private static func initialAmount(of budget: Budget) -> String {
        budget.isSumOfChildren || budget.budget == 0 ? "" : String(Int(budget.budget.rounded()))
    }
}
