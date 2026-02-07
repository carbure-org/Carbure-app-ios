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
    @State private var selectedTab: Int = 0

    // MARK: - Constants

    private enum Layout {
        static let headerPadding: CGFloat = 20
        static let buttonPadding: CGFloat = 5
        static let iconSize: CGFloat = 22
        static let opacity: Double = 0.4
        static let tabBarHeight: CGFloat = 70
        static let tabBarCornerRadius: CGFloat = 25
        static let tabBarPadding: CGFloat = 16
        static let tabIconSize: CGFloat = 24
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
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                headerView
                tabContent
            }

            customTabBar
        }
        .task {
            await loadData()
        }
        .onChange(of: date) { _, _ in
            Task {
                await loadData()
            }
        }
        .fullScreenCover(isPresented: $showMenu) {
            MenuContentView(isShowing: $showMenu)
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
            Image(systemName: SystemImage.menu)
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
            Label("", systemImage: SystemImage.arrowLeft)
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
            Label("", systemImage: SystemImage.arrowRight)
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
    
    private var tabContent: some View {
        Group {
            switch selectedTab {
            case 0:
                NavigationStack {
                    TransactionView(pointedFilter: $pointedFilter, categoryId: -1)
                }
            case 1:
                BudgetListView(pointedFilter: $pointedFilter, date: $date)
                    .environmentObject(budgetViewModel)
                    .environmentObject(categoryViewModel)
            case 2:
                InsightView()
                    .environmentObject(insightViewModel)
            default:
                EmptyView()
            }
        }
        .padding(.bottom, Layout.tabBarHeight)
    }

    private var customTabBar: some View {
        HStack(spacing: 0) {
            tabBarItem(
                icon: SystemImage.transactions,
                iconFilled: SystemImage.transactions,
                title: Strings.transactionsTab(transactionCount),
                tag: 0
            )

            tabBarItem(
                icon: SystemImage.budgetGauge,
                iconFilled: SystemImage.budgetGauge,
                title: Strings.budgetTab,
                tag: 1
            )

            tabBarItem(
                icon: SystemImage.insights,
                iconFilled: SystemImage.insights,
                title: Strings.insightsTab,
                tag: 2
            )
        }
        .padding(.horizontal, Layout.tabBarPadding)
        .padding(.vertical, 12)
        .background(
            ZStack {
                // Blur effect
                RoundedRectangle(cornerRadius: Layout.tabBarCornerRadius)
                    .fill(.ultraThinMaterial)

                // Glass gradient overlay
                RoundedRectangle(cornerRadius: Layout.tabBarCornerRadius)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.2),
                                Color.white.opacity(0.05)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                // Glass border
                RoundedRectangle(cornerRadius: Layout.tabBarCornerRadius)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.5),
                                Color.white.opacity(0.1),
                                Color.pink.opacity(0.2)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
        )
        .shadow(color: Color.black.opacity(0.15), radius: 10, x: 0, y: 5)
        .padding(.horizontal, Layout.tabBarPadding)
        .padding(.bottom, 8)
    }

    private func tabBarItem(icon: String, iconFilled: String, title: String, tag: Int) -> some View {
        let isSelected = selectedTab == tag

        return Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                selectedTab = tag
            }
        }) {
            VStack(spacing: 4) {
                ZStack {
                    // Subtle glow effect for selected tab
                    if isSelected {
                        Circle()
                            .fill(Color.pink.opacity(0.15))
                            .frame(width: 30, height: 30)
                            .blur(radius: 5)
                    }

                    Image(systemName: isSelected ? iconFilled : icon)
                        .font(.system(size: Layout.tabIconSize, weight: isSelected ? .semibold : .regular))
                        .foregroundColor(isSelected ? .pink : .gray)
                        .scaleEffect(isSelected ? 1.05 : 1.0)
                }
                .frame(height: 30)

                Text(title)
                    .font(.system(size: 10, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? .pink : .gray)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - Actions
    
    private func previousMonth() {
        if let newDate = Calendar.current.date(byAdding: .month, value: -1, to: date) {
            date = newDate
        }
    }

    private func nextMonth() {
        if let newDate = Calendar.current.date(byAdding: .month, value: 1, to: date) {
            date = newDate
        }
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
