//
//  MainView.swift
//  carbure
//
//  Created by Ludovic Toinel on 24/10/2023.
//

import SwiftUI

struct MainView: View {

    // MARK: - Environment Objects (Shared ViewModels)

    @EnvironmentObject var transactionViewModel: TransactionViewModel
    @EnvironmentObject var budgetViewModel: BudgetViewModel
    @EnvironmentObject var insightViewModel: InsightViewModel
    @EnvironmentObject var categoryViewModel: CategoryViewModel

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var viewModel = MainViewModel()

    // MARK: - State

    @State private var pointedFilter: Bool = false
    @State private var date = Date()
    /// Load of the displayed month, cancelled when another month is chosen so that a
    /// slower answer for the previous month cannot overwrite the new one.
    @State private var monthLoad: Task<Void, Never>?
    @State private var showMenu = false
    /// Screens pushed on the menu, set by a Siri shortcut opening one of them.
    @State private var menuPath: [MenuDestination] = []
    @ObservedObject private var navigator = AppNavigator.shared
    @State private var selectedTab: Int = Tab.transactions
    /// Detail shown next to the lists on iPad, kept here so it survives tab switches.
    @State private var selectedTransactionId: Int?
    @State private var selectedBudgetId: Int?
    /// Measured height of the floating tab bar, bottom padding included.
    @State private var tabBarHeight: CGFloat = 0
    /// Lets the selection pill slide from one tab to the other.
    @Namespace private var tabSelection

    // MARK: - Constants

    private enum Layout {
        static let headerPadding: CGFloat = 20
        static let buttonPadding: CGFloat = 5
        static let iconSize: CGFloat = 22
        static let opacity: Double = 0.4
        static let tabBarContentSpacing: CGFloat = 12
        static let tabBarCornerRadius: CGFloat = 25
        static let tabBarPadding: CGFloat = 16
        static let tabBarVerticalPadding: CGFloat = 12
        static let tabBarBottomPadding: CGFloat = 8
        static let tabIconSize: CGFloat = 24
        static let tabItemSpacing: CGFloat = 4
        /// Inset of the selection pill from the bar's edge; its corners follow the bar's.
        static let tabPillInset: CGFloat = 6
        static let tabPillOpacity: Double = 0.2
        static let tabIconHeight: CGFloat = 30
        static let tabSelectedScale: CGFloat = 1.05
        static let tabTitleMinimumScale: CGFloat = 0.7
        static let glassHighlightStrong: Double = 0.2
        static let glassHighlightSoft: Double = 0.05
        static let glassBorderStrong: Double = 0.5
        static let glassBorderSoft: Double = 0.1
        static let glassBorderTint: Double = 0.2
        static let glassBorderWidth: CGFloat = 1
        static let shadowOpacity: Double = 0.15
        static let shadowRadius: CGFloat = 10
        static let shadowOffset: CGFloat = 5
        static let demoBadgeHorizontalPadding: CGFloat = 8
        static let demoBadgeVerticalPadding: CGFloat = 2
        static let dateSpacing: CGFloat = 2
        /// Keeps the three tabs grouped on iPad instead of spreading them over the screen.
        static let tabBarMaxWidth: CGFloat = 500
        static let placeholderIconSize: CGFloat = 50
        static let placeholderSpacing: CGFloat = 16
    }

    /// Tags of the tabs, in the order of the tab bar.
    private enum Tab {
        static let transactions = 0
        static let budget = 1
        static let insights = 2
    }

    private enum Timing {
        static let tabSpringResponse: Double = 0.3
        static let tabSpringDamping: Double = 0.7
    }
    
    private enum Strings {
        static func transactionsTab(_ count: Int) -> String { String(format: NSLocalizedString("%d Transactions", comment: "Transactions tab title with count"), count) }
        static let budgetTab = NSLocalizedString("Budget", comment: "Budget tab title")
        static let insightsTab = NSLocalizedString("Insights", comment: "Insights tab title")
        static let filterOn = NSLocalizedString("On", comment: "Toggle enabled accessibility value")
        static let filterOff = NSLocalizedString("Off", comment: "Toggle disabled accessibility value")
        static let demoBadge = NSLocalizedString("DEMO", comment: "Badge shown in the header while the demo mode is active")
        static let demoBadgeAccessibility = NSLocalizedString("Demo mode, sample data", comment: "Demo badge accessibility label")
        static let transactionPlaceholder = NSLocalizedString("Select a transaction", comment: "Detail placeholder when no transaction selected")
        static let menu = NSLocalizedString("Menu", comment: "Menu accessibility label")
        static let menuHint = NSLocalizedString("Opens the settings menu", comment: "Menu accessibility hint")
        static let previousMonth = NSLocalizedString("Previous month", comment: "Previous month button")
        static let previousMonthHint = NSLocalizedString("Shows the previous month", comment: "Previous month button accessibility hint")
        static let nextMonth = NSLocalizedString("Next month", comment: "Next month button")
        static let nextMonthHint = NSLocalizedString("Shows the next month", comment: "Next month button accessibility hint")
        static let filter = NSLocalizedString("Filter pointed transactions", comment: "Filter accessibility label")
        static let filterHint = NSLocalizedString("Hides the transactions already pointed", comment: "Pointed filter toggle accessibility hint")
        static let tabHint = NSLocalizedString("Switches to this tab", comment: "Tab bar item accessibility hint")
    }
    
    // MARK: - Computed Properties
    
    private var transactionCount: Int {
        transactionViewModel.monthTransactionCount
    }
    
    private var formattedDate: String {
        date.monthName()
    }

    private var isDemoMode: Bool {
        CarbureNetworkService.shared.isDemoMode
    }

    /// `nil` once the selected transaction is gone, e.g. after changing month.
    private var selectedTransaction: Transaction? {
        transactionViewModel.transactions.first { $0.id == selectedTransactionId }
    }
    
    // MARK: - Body

    var body: some View {
        screenLayout
        // No `.task` here: `SplashScreenView` performs the initial load, and repeating
        // it on appear used to fire a second round of requests for the same month.
        .onChange(of: date) { _, _ in reloadMonth() }
        .onChange(of: scenePhase) { _, phase in sceneDidChange(to: phase) }
        .onChange(of: navigator.pendingScreen, initial: true) { _, _ in openPendingScreen() }
        .fullScreenCover(isPresented: $showMenu, onDismiss: menuDidClose) {
            MenuContentView(isShowing: $showMenu, path: $menuPath)
        }
    }
    
    // MARK: - View Components

    private var screenLayout: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                headerView
                tabContent
            }

            customTabBar
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { tabBarHeight = $0 }
        }
    }
    
    /// The month stays centered on the screen whatever the widths of the side controls.
    private var headerView: some View {
        HStack {
            menuButton
            Spacer()
            filterToggle
        }
        .overlay { navigationControls }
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
        .accessibilityLabel(Strings.menu)
        .accessibilityHint(Strings.menuHint)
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
        .accessibilityLabel(Strings.previousMonth)
        .accessibilityHint(Strings.previousMonthHint)
    }
    
    private var dateLabel: some View {
        VStack(spacing: Layout.dateSpacing) {
            Text(formattedDate)
                .bold()
                .font(Typography.monthName)
                .accessibilityAddTraits(.isHeader)
            if isDemoMode {
                demoBadge
            }
        }
    }

    private var demoBadge: some View {
        Text(Strings.demoBadge)
            .font(Typography.labelBold)
            .foregroundStyle(Color.pink)
            .padding(.horizontal, Layout.demoBadgeHorizontalPadding)
            .padding(.vertical, Layout.demoBadgeVerticalPadding)
            .background(Capsule().fill(Color.white))
            .accessibilityLabel(Strings.demoBadgeAccessibility)
    }
    
    private var nextMonthButton: some View {
        Button(action: nextMonth) {
            Label("", systemImage: SystemImage.arrowRight)
        }
        .opacity(Layout.opacity)
        .accessibilityLabel(Strings.nextMonth)
        .accessibilityHint(Strings.nextMonthHint)
    }
    
    private var filterToggle: some View {
        Toggle("", isOn: $pointedFilter)
            .labelsHidden()
            .toggleStyle(SwitchToggleStyle(tint: .orange))
            .accessibilityLabel(Strings.filter)
            .accessibilityHint(Strings.filterHint)
            .accessibilityValue(pointedFilter ? Strings.filterOn : Strings.filterOff)
            .onChange(of: pointedFilter) { _, newValue in
                transactionViewModel.filterPointed = newValue
            }
    }
    
    private var tabContent: some View {
        Group {
            switch selectedTab {
            case Tab.transactions:
                transactionsTab
            case Tab.budget:
                BudgetListView(pointedFilter: $pointedFilter, date: $date, selectedBudgetId: $selectedBudgetId)
                    .environmentObject(budgetViewModel)
                    .environmentObject(categoryViewModel)
            case Tab.insights:
                InsightView()
                    .environmentObject(insightViewModel)
            default:
                EmptyView()
            }
        }
        // Pull to refresh: everything is loaded again, whatever the server says changed
        .refreshable { await refresh() }
        // The content runs under the floating bar, so its background reaches the screen
        // edge; scroll views and fixed layouts keep their last items clear of the bar.
        .contentMargins(.bottom, tabBarClearance, for: .scrollContent)
        .environment(\.tabBarClearance, tabBarClearance)
    }

    private var tabBarClearance: CGFloat {
        tabBarHeight + Layout.tabBarContentSpacing
    }

    /// iPad: the list and the opened transaction side by side, like the Budget tab.
    @ViewBuilder private var transactionsTab: some View {
        if horizontalSizeClass == .regular {
            NavigationSplitView {
                TransactionView(pointedFilter: $pointedFilter, categoryId: TransactionViewModel.allCategories, selection: $selectedTransactionId)
            } detail: {
                transactionDetail
            }
        } else {
            NavigationStack {
                TransactionView(pointedFilter: $pointedFilter, categoryId: TransactionViewModel.allCategories)
            }
        }
    }

    @ViewBuilder private var transactionDetail: some View {
        if let transaction = selectedTransaction {
            // Own stack so "Categorize" pushes inside the detail column; the identity
            // resets it when another transaction is selected.
            NavigationStack {
                TransactionDetailView(transaction: transaction)
            }
            .id(transaction.id)
        } else {
            transactionPlaceholder
        }
    }

    private var transactionPlaceholder: some View {
        VStack(spacing: Layout.placeholderSpacing) {
            Image(systemName: SystemImage.transactions)
                .font(.system(size: Layout.placeholderIconSize))
                .foregroundColor(.secondary)
            Text(Strings.transactionPlaceholder)
                .font(Typography.headline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var customTabBar: some View {
        HStack(spacing: 0) {
            tabBarItem(
                icon: SystemImage.transactions,
                iconFilled: SystemImage.transactions,
                title: Strings.transactionsTab(transactionCount),
                tag: Tab.transactions
            )

            tabBarItem(
                icon: SystemImage.budgetGauge,
                iconFilled: SystemImage.budgetGauge,
                title: Strings.budgetTab,
                tag: Tab.budget
            )

            tabBarItem(
                icon: SystemImage.insights,
                iconFilled: SystemImage.insights,
                title: Strings.insightsTab,
                tag: Tab.insights
            )
        }
        .padding(Layout.tabPillInset)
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
                                Color.white.opacity(Layout.glassHighlightStrong),
                                Color.white.opacity(Layout.glassHighlightSoft)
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
                                Color.white.opacity(Layout.glassBorderStrong),
                                Color.white.opacity(Layout.glassBorderSoft),
                                Color.pink.opacity(Layout.glassBorderTint)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: Layout.glassBorderWidth
                    )
            }
        )
        .shadow(
            color: Color.black.opacity(Layout.shadowOpacity),
            radius: Layout.shadowRadius,
            x: 0,
            y: Layout.shadowOffset
        )
        .frame(maxWidth: Layout.tabBarMaxWidth)
        .padding(.horizontal, Layout.tabBarPadding)
        .padding(.bottom, Layout.tabBarBottomPadding)
    }

    private func tabBarItem(icon: String, iconFilled: String, title: String, tag: Int) -> some View {
        let isSelected = selectedTab == tag

        return Button(action: {
            withAnimation(.spring(response: Timing.tabSpringResponse, dampingFraction: Timing.tabSpringDamping)) {
                selectedTab = tag
            }
        }) {
            VStack(spacing: Layout.tabItemSpacing) {
                Image(systemName: isSelected ? iconFilled : icon)
                    .font(.system(size: Layout.tabIconSize, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? .pink : .gray)
                    .scaleEffect(isSelected ? Layout.tabSelectedScale : 1.0)
                    .frame(height: Layout.tabIconHeight)
                    // The checkmark symbol of the Transactions icon carries an automatic
                    // Selected trait that VoiceOver announced on every tab.
                    .accessibilityRemoveTraits(.isSelected)

                Text(title)
                    .font(Typography.detail.weight(isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? .pink : .gray)
                    .lineLimit(1)
                    .minimumScaleFactor(Layout.tabTitleMinimumScale)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Layout.tabBarVerticalPadding - Layout.tabPillInset)
            .background {
                if isSelected {
                    // Concentric with the bar: its radius minus the inset.
                    RoundedRectangle(cornerRadius: Layout.tabBarCornerRadius - Layout.tabPillInset, style: .continuous)
                        .fill(Color.pink.opacity(Layout.tabPillOpacity))
                        .matchedGeometryEffect(id: "selectedTab", in: tabSelection)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel(title)
        .accessibilityHint(Strings.tabHint)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityRemoveTraits(isSelected ? [] : .isSelected)
    }
    
    // MARK: - Actions
    
    private func previousMonth() {
        if let newDate = Calendar.gregorian.date(byAdding: .month, value: -1, to: date) {
            date = newDate
        }
    }

    private func nextMonth() {
        if let newDate = Calendar.gregorian.date(byAdding: .month, value: 1, to: date) {
            date = newDate
        }
    }
    
    private func toggleMenu() {
        showMenu.toggle()
    }
    
    /// Show the screen asked by a Siri shortcut: a tab, or a screen of the menu.
    private func openPendingScreen() {
        guard let screen = navigator.takePendingScreen() else { return }
        switch screen {
        case .transactions, .unpointedTransactions:
            selectTab(Tab.transactions)
            if screen == .unpointedTransactions { pointedFilter = true }
        case .budgets:
            selectTab(Tab.budget)
        case .insights:
            selectTab(Tab.insights)
        case .trends:
            openMenu(at: .trend)
        case .bankSync:
            // A read-only member cannot synchronize: the menu does not offer it
            if UserAccess.shared.isReadOnly {
                _ = navigator.takeSyncRequest()
                openMenu(at: nil)
            } else {
                openMenu(at: .bankSync)
            }
        }
    }

    private func selectTab(_ tab: Int) {
        showMenu = false
        selectedTab = tab
    }

    private func openMenu(at destination: MenuDestination?) {
        menuPath = destination.map { [$0] } ?? []
        showMenu = true
    }

    /// The menu opens on its list next time; the month is reloaded (see `reloadMonth`).
    private func menuDidClose() {
        menuPath = []
        reloadMonth()
    }

    /// Back from the background, reload the data changed meanwhile on the server.
    private func sceneDidChange(to phase: ScenePhase) {
        Task { await viewModel.sceneDidChange(to: phase) }
    }

    /// Pull to refresh: the categories, the displayed month and the sub-budgets of the open
    /// budget, loaded again.
    /// SwiftUI cancels the refresh task when the content changes while it runs: the reload
    /// runs in a task of its own, awaited so that the spinner stays until it ends.
    private func refresh() async {
        reloadMonth()
        let month = monthLoad
        await Task {
            async let categories: () = categoryViewModel.loadCategories()
            async let subBudgets: () = budgetViewModel.reloadSubBudgets()
            _ = await (categories, month?.value, subBudgets)
        }.value
    }

    /// Load the displayed month again: after a month change, and when the menu closes
    /// as a bank synchronization may have brought new transactions.
    private func reloadMonth() {
        monthLoad?.cancel()
        let month = date
        monthLoad = Task {
            async let transactions: () = transactionViewModel.loadTransactions(for: month)
            async let budgets: () = budgetViewModel.loadBudgets(for: month)
            async let insights: () = insightViewModel.loadInsights(for: month)
            _ = await (transactions, budgets, insights)
        }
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
