//
//  BudgetCopyButton.swift
//  carbure
//
//  Created by Ludovic Toinel on 20/12/2026.
//

import SwiftUI

/// Offers to copy the budgets of the previous month to the one of `date`, after a choice:
/// only the missing ones, or over those already set.
struct BudgetCopyButton: View {

    // MARK: - Properties

    /// Month shown, to which the budgets are copied.
    let date: Date

    @EnvironmentObject private var budgetViewModel: BudgetViewModel
    @State private var isChoosing = false
    @State private var isCopying = false
    /// Refusal of the last copy.
    @State private var copyError: Error?

    // MARK: - Constants

    private enum Layout {
        static let verticalPadding: CGFloat = 4
    }

    private enum Strings {
        static let title = NSLocalizedString("Copy the budgets", comment: "Title of the choice of the copy of the budgets")
        static let missing = NSLocalizedString("Fill in only (keep the amounts already set)", comment: "Choice: copy only the missing budgets")
        static let overwrite = NSLocalizedString("Overwrite the budgets of the displayed month", comment: "Choice: copy over the budgets already set")
        static let cancel = NSLocalizedString("Cancel", comment: "Cancel button")
        static let dismiss = NSLocalizedString("OK", comment: "Dismiss button")
        static func copy(from month: String) -> String {
            String(format: NSLocalizedString("Copy budgets from %@", comment: "Button copying the budgets of the previous month"), month)
        }
        static func help(_ month: String) -> String {
            String(format: NSLocalizedString("Copies the budgets of %@ to the displayed month.", comment: "Help of the copy of the budgets"), month)
        }
    }

    // MARK: - Computed Properties

    private var source: String { date.previousMonth.monthOnlyName() }

    private var isShowingError: Binding<Bool> {
        Binding { copyError != nil } set: { if !$0 { copyError = nil } }
    }

    // MARK: - Body

    var body: some View {
        Button { isChoosing = true } label: {
            Label(Strings.copy(from: source), systemImage: SystemImage.copy)
                .font(Typography.label)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Layout.verticalPadding)
        }
        .buttonStyle(.bordered)
        .disabled(isCopying)
        // An alert, not a confirmation dialog: on iPad the dialog is a narrow popover that cuts the long choices
        .alert(Strings.title, isPresented: $isChoosing) {
            Button(Strings.missing) { copy(overwrite: false) }
            Button(Strings.overwrite, role: .destructive) { copy(overwrite: true) }
            Button(Strings.cancel, role: .cancel) {}
        } message: {
            Text(Strings.help(source))
        }
        .alert(Strings.title, isPresented: isShowingError) {
            Button(Strings.dismiss, role: .cancel) {}
        } message: {
            Text(copyError?.localizedDescription ?? "")
        }
    }

    // MARK: - Actions

    private func copy(overwrite: Bool) {
        isCopying = true
        Task {
            defer { isCopying = false }
            do {
                try await budgetViewModel.copyPreviousMonth(to: date, overwrite: overwrite)
            } catch {
                copyError = error
            }
        }
    }
}
