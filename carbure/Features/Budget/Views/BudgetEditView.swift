//
//  BudgetEditView.swift
//  carbure
//
//  Created by Ludovic Toinel on 05/01/2025.
//

import SwiftUI

struct BudgetEditView: View {
    
    // MARK: - Properties
    
    @Binding var showPopup: Bool
    /// Budget being edited. Read-only: the server is the source of truth and the
    /// budget list is refreshed from it once the change is applied.
    let budget: Budget
    @Binding var date: Date

    @EnvironmentObject private var budgetViewModel: BudgetViewModel
    @EnvironmentObject private var categoryViewModel: CategoryViewModel

    @State private var draft: BudgetDraft
    @FocusState private var isTextFieldFocused: Bool
    @State private var isSaving = false
    /// Height of the fields: the editor takes no more, and scrolls when the keyboard leaves less.
    @State private var contentHeight: CGFloat?
    /// Refusal of the last save, shown above the buttons.
    @State private var saveError: Error?
    
    // MARK: - Constants
    
    private enum Layout {
        static let contentSpacing: CGFloat = 16
        static let textFieldPadding: CGFloat = 12
        static let cornerRadius: CGFloat = 8
        static let modalCornerRadius: CGFloat = 12
        static let modalPadding: CGFloat = 40
        static let shadowRadius: CGFloat = 10
        static let buttonSpacing: CGFloat = 12
        static let labelSpacing: CGFloat = 4
        static let choiceSpacing: CGFloat = 8
        static let choiceVerticalPadding: CGFloat = 8
        /// A text area, as in the portal: 3 lines shown, growing up to 6 (200 characters at most).
        static let noteMinimumLines = 3
        static let noteMaximumLines = 6
        static let buttonHorizontalPadding: CGFloat = 20
        static let buttonVerticalPadding: CGFloat = 10
        static let dismissDuration: Double = 0.2
    }
    
    private enum Strings {
        static let title = NSLocalizedString("Edit Budget", comment: "Budget editor title")
        static let placeholder = "0"
        static let cancel = NSLocalizedString("Cancel", comment: "Cancel button")
        static let apply = NSLocalizedString("Apply", comment: "Apply button")
        static let invalidInput = NSLocalizedString("Please enter a valid whole number", comment: "Budget amount validation error")
        static let applyHint = NSLocalizedString("Saves the new budget amount", comment: "Apply button accessibility hint")
        static let applyDisabledHint = NSLocalizedString("Enter a valid amount to enable", comment: "Disabled apply button accessibility hint")
        static let setAmount = NSLocalizedString("Set amount", comment: "Choice: the category has a budget of its own")
        static let childrenHelp = NSLocalizedString("Without a set amount, the budget of the category is the sum of the budgets of its sub-categories.", comment: "Help of the choice of the budget of a parent category")
        static let noBudget = NSLocalizedString("No budget for this category", comment: "Switch removing the budget of a category")
        static let note = NSLocalizedString("Note", comment: "Label of the note of a budget")
        static let notePlaceholder = NSLocalizedString("E.g. school canteen + holiday club", comment: "Example of a note of a budget")
        static func sumOfChildren(_ amount: String) -> String {
            String(format: NSLocalizedString("Sum of the sub-categories (%@)", comment: "Choice: the budget is the sum of those of the sub-categories"), amount)
        }
        static func currentBudget(_ amount: String) -> String {
            String(format: NSLocalizedString("Current: %@", comment: "Current budget amount"), amount)
        }
    }
    
    // MARK: - Computed Properties
    
    private var category: Category {
        categoryViewModel.category(for: budget.id)
    }
    
    private var isValidInput: Bool {
        draft.amount != nil
    }
    
    private var formattedCurrentBudget: String {
        Strings.currentBudget(BudgetViewModel.displayedAmount(of: budget) { AmountFormatter.wholeCurrency($0) })
    }
    
    // MARK: - Initialization
    
    init(showPopup: Binding<Bool>, budget: Budget, date: Binding<Date>) {
        self._showPopup = showPopup
        self.budget = budget
        self._date = date
        self._draft = State(initialValue: BudgetDraft(budget: budget))
    }
    
    // MARK: - Body
    
    var body: some View {
        ZStack {
            modalContent
        }
        .onAppear {
            isTextFieldFocused = !draft.isWithoutAmount
        }
    }
    
    // MARK: - View Components

    private var modalContent: some View {
        ScrollView {
            fields
                .padding()
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: contentHeight ?? .infinity)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Layout.modalCornerRadius))
        .compositingGroup()
        .shadow(radius: Layout.shadowRadius)
        .padding(Layout.modalPadding)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(String(format: NSLocalizedString("Budget editor for %@", comment: "Budget editor accessibility label format"), category.name))
    }
    
    private var fields: some View {
        VStack(spacing: Layout.contentSpacing) {
            titleView
            currentBudgetLabel
            if draft.hasSubcategories {
                childrenChoice
            } else {
                Toggle(Strings.noBudget, isOn: withoutAmount)
                    .font(Typography.label)
            }
            if !draft.isWithoutAmount {
                textFieldView
            }
            if budgetViewModel.hasNotes {
                noteView
            }
            if let saveError {
                errorLabel(saveError.localizedDescription)
            }
            buttonBar
        }
    }

    /// Whether the budget has no amount of its own; the amount takes the keyboard as soon as it shows.
    private var withoutAmount: Binding<Bool> {
        Binding {
            draft.isWithoutAmount
        } set: { isWithout in
            draft.isWithoutAmount = isWithout
            isTextFieldFocused = !isWithout
        }
    }

    /// For a category with sub-categories: the sum of their budgets, or an amount of its own.
    private var childrenChoice: some View {
        VStack(alignment: .leading, spacing: 0) {
            choiceRow(
                Strings.sumOfChildren(AmountFormatter.wholeCurrency(budget.children_budget ?? 0)),
                isSelected: draft.isWithoutAmount
            ) { withoutAmount.wrappedValue = true }
            choiceRow(Strings.setAmount, isSelected: !draft.isWithoutAmount) { withoutAmount.wrappedValue = false }
            Text(Strings.childrenHelp)
                .font(Typography.caption)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Layout.labelSpacing)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func choiceRow(_ title: String, isSelected: Bool, select: @escaping () -> Void) -> some View {
        Button(action: select) {
            HStack(spacing: Layout.choiceSpacing) {
                Image(systemName: isSelected ? SystemImage.choiceSelected : SystemImage.choiceUnselected)
                    .foregroundColor(isSelected ? .blue : .secondary)
                    .accessibilityHidden(true)
                Text(title)
                    .font(Typography.label)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.vertical, Layout.choiceVerticalPadding)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var noteView: some View {
        VStack(alignment: .leading, spacing: Layout.labelSpacing) {
            Text(Strings.note)
                .font(Typography.caption)
                .foregroundColor(.secondary)
                .accessibilityHidden(true)
            TextField(Strings.notePlaceholder, text: $draft.note, axis: .vertical)
                .lineLimit(Layout.noteMinimumLines...Layout.noteMaximumLines)
                .padding(Layout.textFieldPadding)
                .background(Color(UIColor.systemGray6))
                .cornerRadius(Layout.cornerRadius)
                .accessibilityLabel(Strings.note)
        }
    }

    private var titleView: some View {
        Text(Strings.title)
            .font(Typography.editTitle)
            .accessibilityAddTraits(.isHeader)
    }
    
    private var currentBudgetLabel: some View {
        Text(formattedCurrentBudget)
            .font(Typography.caption)
            .foregroundColor(.secondary)
    }
    
    private var textFieldView: some View {
        VStack(alignment: .leading, spacing: Layout.labelSpacing) {
            TextField(Strings.placeholder, text: $draft.amountText)
                .padding(Layout.textFieldPadding)
                .background(Color(UIColor.systemGray6))
                .cornerRadius(Layout.cornerRadius)
                .keyboardType(.numberPad)
                .focused($isTextFieldFocused)
                .accessibilityLabel(NSLocalizedString("Budget amount", comment: "Budget amount accessibility label"))
                .accessibilityHint(NSLocalizedString("Enter the budget amount", comment: "Budget amount input hint"))
            
            if draft.isAmountInvalid {
                errorLabel(Strings.invalidInput)
            }
        }
    }
    
    private func errorLabel(_ message: String) -> some View {
        Text(message)
            .font(Typography.caption)
            .foregroundColor(.red)
    }
    
    private var buttonBar: some View {
        HStack(spacing: Layout.buttonSpacing) {
            cancelButton
            Spacer()
            applyButton
        }
    }
    
    private var cancelButton: some View {
        Button(action: dismissModal) {
            Text(Strings.cancel)
                .font(Typography.editButton)
                .foregroundColor(.secondary)
        }
        .accessibilityLabel(NSLocalizedString("Cancel budget editing", comment: "Cancel button accessibility label"))
    }

    private var applyButton: some View {
        Button(action: applyChanges) {
            Text(Strings.apply)
                .font(Typography.editButton)
                .foregroundColor(.white)
                .padding(.horizontal, Layout.buttonHorizontalPadding)
                .padding(.vertical, Layout.buttonVerticalPadding)
                .background(isValidInput ? Color.blue : Color.gray)
                .cornerRadius(Layout.cornerRadius)
        }
        .disabled(!isValidInput || isSaving)
        .accessibilityLabel(NSLocalizedString("Apply budget changes", comment: "Apply button accessibility label"))
        .accessibilityHint(isValidInput ? Strings.applyHint : Strings.applyDisabledHint)
    }
    
    // MARK: - Actions
    
    private func dismissModal() {
        isTextFieldFocused = false
        withAnimation(.easeInOut(duration: Layout.dismissDuration)) {
            showPopup = false
        }
    }
    
    /// Save the new amount, and close once the server accepted it; the month's budgets
    /// are then reloaded from the server.
    private func applyChanges() {
        guard let amount = draft.amount else { return }
        isSaving = true
        saveError = nil
        Task {
            defer { isSaving = false }
            do {
                try await budgetViewModel.createBudget(
                    categoryId: budget.id,
                    amount: amount,
                    note: draft.changedNote,
                    date: date
                )
                dismissModal()
            } catch {
                saveError = error
            }
        }
    }
}

// MARK: - Preview

#Preview {
    @Previewable @State var showPopup = true
    @Previewable @State var date = Date()
    let budget = Budget(
        id: 1,
        name: "Groceries",
        budget: 500,
        consummed: 350,
        progress: 70
    )
    
    ZStack {
        Color.gray.opacity(0.2)
            .ignoresSafeArea()
        
        if showPopup {
            BudgetEditView(
                showPopup: $showPopup,
                budget: budget,
                date: $date
            )
            .environmentObject(BudgetViewModel())
            .environmentObject(CategoryViewModel())
        }
    }
}
