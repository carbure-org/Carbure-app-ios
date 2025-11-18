//
//  MainView.swift
//  carbure
//
//  Created by Ludovic Toinel on 24/10/2023.
//  Refactored to MVVM Clean: November 16, 2025
//

import SwiftUI

struct MainView: View {
    
    // MARK: - Environment Objects (Shared ViewModels)
    
    @EnvironmentObject var transactionViewModel: TransactionViewModel
    @EnvironmentObject var budgetViewModel: BudgetViewModel
    @EnvironmentObject var insightViewModel: InsightViewModel
    @EnvironmentObject var categoryViewModel: CategoryViewModel
    
    // MARK: - State
    
    @State private var pointedFilter: Bool = false
    @State private var date = Date()
    @State private var showMenu = false
    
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
        static func transactionsTab(_ count: Int) -> String { String(format: NSLocalizedString("%d Transactions", comment: "Transactions tab title with count"), count) }
        static let budgetTab = NSLocalizedString("Budget", comment: "Budget tab title")
        static let insightsTab = NSLocalizedString("Insights", comment: "Insights tab title")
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
        .accessibilityLabel(NSLocalizedString("Menu", comment: "Menu accessibility label"))
        .accessibilityHint(NSLocalizedString("Opens the settings menu", comment: "Menu accessibility hint"))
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
        .accessibilityLabel(NSLocalizedString("Previous month", comment: "Previous month button"))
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
        .accessibilityLabel(NSLocalizedString("Next month", comment: "Next month button"))
    }
    
    private var filterToggle: some View {
        Toggle("", isOn: $pointedFilter)
            .labelsHidden()
            .toggleStyle(SwitchToggleStyle(tint: .orange))
            .accessibilityLabel(NSLocalizedString("Filter pointed transactions", comment: "Filter accessibility label"))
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
        TransactionView(pointedFilter: $pointedFilter)
            .tabItem {
                Text(Strings.transactionsTab(transactionCount))
                Image(systemName: "checkmark.rectangle.stack")
            }
    }
    
    private var budgetTab: some View {
        BudgetListView(pointedFilter: $pointedFilter, date: $date)
            .environmentObject(budgetViewModel)
            .environmentObject(categoryViewModel)
            .tabItem {
                Text(Strings.budgetTab)
                Image(systemName: "gauge.open.with.lines.needle.33percent")
            }
    }
    
    private var insightsTab: some View {
        InsightView()
            .environmentObject(insightViewModel)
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
        // Load from shared ViewModels
        async let transactionsTask: () = transactionViewModel.loadTransactions(for: date)
        async let budgetsTask: () = budgetViewModel.loadBudgets(for: date)
        async let insightsTask: () = insightViewModel.loadInsights(for: date)
        
        await transactionsTask
        await budgetsTask
        await insightsTask
        
        // No need to update bindings! ViewModels are @Published and shared via @EnvironmentObject
    }
}

// MARK: - Preview

#Preview {
    MainView()
        .environmentObject(TransactionViewModel())
        .environmentObject(BudgetViewModel())
        .environmentObject(InsightViewModel())
        .environmentObject(CategoryViewModel())
}
