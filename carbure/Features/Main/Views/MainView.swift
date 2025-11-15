//
//  MainView.swift
//  carbure
//
//  Created by Ludovic Toinel on 24/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

struct MainView: View {
    
    // MARK: - Properties
    
    @StateObject private var transactionViewModel = TransactionViewModel()
    @StateObject private var budgetViewModel = BudgetViewModel()
    @StateObject private var insightViewModel = InsightViewModel()
    
    @State var pointedFilter: Bool
    @State private var date = Date()
    @State private var showMenu = false
    
    // Legacy bindings for backward compatibility (will be removed)
    @Binding var transactions: [Transaction]
    @Binding var budgets: [Budget]
    @Binding var insights: [Insight]
    
    // MARK: - Constants
    
    private enum Layout {
        static let headerPadding: CGFloat = 20
        static let buttonPadding: CGFloat = 5
        static let iconSize: CGFloat = 22
        static let opacity: Double = 0.4
    }
    
    private enum Typography {
        static let monthName = Font.custom("Helvetica Neue", size: 20.0)
    }
    
    private enum Strings {
        static func transactionsTab(_ count: Int) -> String { "\(count) Transactions" }
        static let budgetTab = "Budget"
        static let insightsTab = "Insights"
    }
    
    // MARK: - Computed Properties
    
    private var transactionCount: Int {
        transactionViewModel.transactionCount
    }
    
    private var formattedDate: String {
        date.monthName()
    }
    
    // MARK: - Body
    
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                headerView
                tabView
            }
            .task {
                await loadData()
            }
            .onChange(of: date) { _, _ in
                Task {
                    await loadData()
                }
            }
            
            MenuView(isShowing: $showMenu)
        }
    }
    
    // MARK: - View Components
    
    private var headerView: some View {
        HStack {
            menuButton
            Spacer()
            navigationControls
            Spacer()
            filterToggle
        }
        .padding(Layout.headerPadding)
        .background(Color.pink)
        .foregroundColor(.white)
    }
    
    private var menuButton: some View {
        Button(action: toggleMenu) {
            Image(systemName: "line.3.horizontal")
                .frame(alignment: .leading)
                .font(.system(size: Layout.iconSize))
                .padding(Layout.buttonPadding)
        }
        .accessibilityLabel("Menu")
        .accessibilityHint("Opens the settings menu")
    }
    
    private var navigationControls: some View {
        HStack {
            previousMonthButton
            dateLabel
            nextMonthButton
        }
    }
    
    private var previousMonthButton: some View {
        Button(action: previousMonth) {
            Label("", systemImage: "arrowtriangle.left.fill")
        }
        .opacity(Layout.opacity)
        .accessibilityLabel("Previous month")
    }
    
    private var dateLabel: some View {
        Text(formattedDate)
            .bold()
            .font(Typography.monthName)
            .accessibilityAddTraits(.isHeader)
    }
    
    private var nextMonthButton: some View {
        Button(action: nextMonth) {
            Label("", systemImage: "arrowtriangle.right.fill")
        }
        .opacity(Layout.opacity)
        .accessibilityLabel("Next month")
    }
    
    private var filterToggle: some View {
        Toggle("", isOn: $pointedFilter)
            .labelsHidden()
            .toggleStyle(SwitchToggleStyle(tint: .orange))
            .accessibilityLabel("Filter pointed transactions")
            .accessibilityValue(pointedFilter ? "On" : "Off")
            .onChange(of: pointedFilter) { _, newValue in
                transactionViewModel.filterPointed = newValue
            }
    }
    
    private var tabView: some View {
        TabView {
            transactionsTab
            budgetTab
            insightsTab
        }
    }
    
    private var transactionsTab: some View {
        TransactionView(
            transactions: Binding(
                get: { transactionViewModel.transactions },
                set: { _ in }
            ),
            pointedFilter: $pointedFilter
        )
        .tabItem {
            Text(Strings.transactionsTab(transactionCount))
            Image(systemName: "checkmark.rectangle.stack")
        }
    }
    
    private var budgetTab: some View {
        BudgetListView(
            budgets: Binding(
                get: { budgetViewModel.budgets },
                set: { _ in }
            ),
            transactions: Binding(
                get: { transactionViewModel.transactions },
                set: { _ in }
            ),
            pointedFilter: $pointedFilter,
            date: $date
        )
        .tabItem {
            Text(Strings.budgetTab)
            Image(systemName: "gauge.open.with.lines.needle.33percent")
        }
    }
    
    private var insightsTab: some View {
        InsightView(
            insights: Binding(
                get: { insightViewModel.insights },
                set: { _ in }
            )
        )
        .tabItem {
            Text(Strings.insightsTab)
            Image(systemName: "wand.and.stars")
        }
    }
    
    // MARK: - Actions
    
    private func previousMonth() {
        date = Calendar.current.date(byAdding: .month, value: -1, to: date)!
    }
    
    private func nextMonth() {
        date = Calendar.current.date(byAdding: .month, value: 1, to: date)!
    }
    
    private func toggleMenu() {
        showMenu.toggle()
    }
    
    private func loadData() async {
        // Load from ViewModels
        async let transactionsTask = transactionViewModel.loadTransactions(for: date)
        async let budgetsTask = budgetViewModel.loadBudgets(for: date)
        async let insightsTask = insightViewModel.loadInsights(for: date)
        
        await transactionsTask
        await budgetsTask
        await insightsTask
        
        // Update legacy bindings for backward compatibility
        transactions = transactionViewModel.transactions
        budgets = budgetViewModel.budgets
        insights = insightViewModel.insights
    }
}

// MARK: - Preview

#Preview {
    @Previewable @State var transactions: [Transaction] = []
    @Previewable @State var budgets: [Budget] = []
    @Previewable @State var insights: [Insight] = []
    
    MainView(
        pointedFilter: false,
        transactions: $transactions,
        budgets: $budgets,
        insights: $insights
    )
}
