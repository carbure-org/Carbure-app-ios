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

    @State private var textValue: String
    @FocusState private var isTextFieldFocused: Bool
    @State private var isSaving = false
    /// Refusal of the last save, shown under the amount.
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
        static func currentBudget(_ amount: String) -> String {
            String(format: NSLocalizedString("Current: %@", comment: "Current budget amount"), amount)
        }
    }
    
    // MARK: - Computed Properties
    
    private var category: Category {
        categoryViewModel.category(for: budget.id)
    }
    
    private var isValidInput: Bool {
        (parsedValue ?? 0) > 0
    }
    
    private var parsedValue: Int? {
        Int(textValue)
    }
    
    private var formattedCurrentBudget: String {
        Strings.currentBudget(AmountFormatter.wholeCurrency(budget.budget))
    }
    
    // MARK: - Initialization
    
    init(showPopup: Binding<Bool>, budget: Budget, date: Binding<Date>) {
        self._showPopup = showPopup
        self.budget = budget
        self._date = date
        self._textValue = State(initialValue: String(Int(budget.budget.rounded())))
    }
    
    // MARK: - Body
    
    var body: some View {
        ZStack {
            modalContent
        }
        .onAppear {
            isTextFieldFocused = true
        }
    }
    
    // MARK: - View Components

    private var modalContent: some View {
        VStack(spacing: Layout.contentSpacing) {
            titleView
            currentBudgetLabel
            textFieldView
            buttonBar
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Layout.modalCornerRadius))
        .compositingGroup()
        .shadow(radius: Layout.shadowRadius)
        .padding(Layout.modalPadding)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(String(format: NSLocalizedString("Budget editor for %@", comment: "Budget editor accessibility label format"), category.name))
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
            TextField(Strings.placeholder, text: $textValue)
                .padding(Layout.textFieldPadding)
                .background(Color(UIColor.systemGray6))
                .cornerRadius(Layout.cornerRadius)
                .keyboardType(.numberPad)
                .focused($isTextFieldFocused)
                .accessibilityLabel(NSLocalizedString("Budget amount", comment: "Budget amount accessibility label"))
                .accessibilityHint(NSLocalizedString("Enter the budget amount in euros", comment: "Budget amount input hint"))
            
            if !textValue.isEmpty && !isValidInput {
                errorLabel(Strings.invalidInput)
            } else if let saveError {
                errorLabel(saveError.localizedDescription)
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
        guard let value = parsedValue, value > 0 else { return }
        isSaving = true
        saveError = nil
        Task {
            defer { isSaving = false }
            do {
                try await budgetViewModel.createBudget(categoryId: budget.id, amount: Double(value), date: date)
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
