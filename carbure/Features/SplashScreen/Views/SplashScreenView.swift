//
//  SplashScreenView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

struct SplashScreenView: View {
    
    // MARK: - Properties
    
    @StateObject private var categoryViewModel = CategoryViewModel()
    @StateObject private var transactionViewModel = TransactionViewModel()
    @StateObject private var budgetViewModel = BudgetViewModel()
    @StateObject private var insightViewModel = InsightViewModel()
    
    @State private var showMainView = false
    @State private var animationScale = Layout.initialScale
    @State private var animationOpacity = Layout.initialOpacity
    @State private var loadingProgress: Double = 0.0
    @State private var loadingMessage: String = ""
    
    // MARK: - Constants
    
    private enum Layout {
        static let iconSize: CGFloat = 120
        static let loaderScale: CGFloat = 1.4
        static let loaderPadding: CGFloat = 40
        static let titlePadding: CGFloat = 10
        static let versionPadding: CGFloat = 5
        static let progressBarWidth: CGFloat = 200
        static let initialScale: CGFloat = 0.8
        static let finalScale: CGFloat = 0.9
        static let initialOpacity: Double = 0.5
        static let finalOpacity: Double = 1.0
    }
    
    private enum Typography {
        static let title = Font.custom("Futura Bold", size: 35)
        static let version = Font.custom("Futura Medium", size: 18)
        static let footer = Font.custom("Futura Medium", size: 14)
        static let build = Font.custom("Futura Medium Italic", size: 12)
        static let loadingMessage = Font.custom("Futura Medium", size: 14)
    }
    
    private enum Timing {
        static let animationDuration: Double = 1.2
        static let minimumDisplayTime: Double = 2.0
        static let transitionDuration: Double = 0.4
    }
    
    private enum Strings {
        static let appName = "Carbure"
        static let footer = "Made with 💖 by Ludo & Sterenn"
        static func version(_ v: String) -> String { "Version v\(v)" }
        static func build(_ b: String) -> String { "Build \(b)" }
    }
    
    // MARK: - Computed Properties
    
    private var versionText: String {
        Strings.version(AppData.version())
    }
    
    private var buildText: String {
        Strings.build(AppData.buildVersion())
    }
    
    // MARK: - Body
    
    var body: some View {
        ZStack {
            if showMainView {
                mainView
                    .transition(.opacity)
            } else {
                splashView
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: Timing.transitionDuration), value: showMainView)
    }
    
    // MARK: - View Components
    
    private var splashView: some View {
        ZStack {
            backgroundView
            contentView
        }
        .task {
            await loadData()
        }
    }
    
    private var backgroundView: some View {
        Color.pink
            .ignoresSafeArea()
    }
    
    private var contentView: some View {
        VStack(spacing: 0) {
            Spacer()
            appIconView
            appTitleView
            versionInfoView
            loaderView
            Spacer()
            footerView
        }
        .scaleEffect(animationScale)
        .opacity(animationOpacity)
        .foregroundColor(.white)
        .onAppear {
            animateEntrance()
        }
    }
    
    private var appIconView: some View {
        Image(uiImage: UIImage(named: AppData.icon())!)
            .resizable()
            .frame(width: Layout.iconSize, height: Layout.iconSize)
            .accessibilityLabel("Carbure app icon")
            .accessibilityHidden(true)
    }
    
    private var appTitleView: some View {
        Text(Strings.appName)
            .font(Typography.title)
            .padding(Layout.titlePadding)
            .accessibilityAddTraits(.isHeader)
    }
    
    private var versionInfoView: some View {
        Text(versionText)
            .font(Typography.version)
            .padding(Layout.versionPadding)
            .accessibilityLabel(versionText)
    }
    
    private var loaderView: some View {
        VStack(spacing: Layout.titlePadding) {
            // Circular progress indicator
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                .scaleEffect(Layout.loaderScale, anchor: .center)
                .accessibilityLabel("Loading data")
            
            // Progress bar
            ProgressView(value: loadingProgress, total: 1.0)
                .progressViewStyle(LinearProgressViewStyle(tint: .white))
                .frame(width: Layout.progressBarWidth)
                .padding(.top, Layout.versionPadding)
                .accessibilityLabel("Loading progress: \(Int(loadingProgress * 100))%")
            
            // Loading message
            if !loadingMessage.isEmpty {
                Text(loadingMessage)
                    .font(Typography.loadingMessage)
                    .padding(.top, Layout.versionPadding)
                    .accessibilityLabel(loadingMessage)
            }
        }
        .padding(Layout.loaderPadding)
    }
    
    private var footerView: some View {
        VStack(spacing: Layout.versionPadding) {
            Text(Strings.footer)
                .font(Typography.footer)
                .padding(Layout.versionPadding)
            
            Text(buildText)
                .font(Typography.build)
                .accessibilityLabel(buildText)
        }
    }
    
    private var mainView: some View {
        MainView(
            pointedFilter: false,
            transactions: Binding(
                get: { transactionViewModel.transactions },
                set: { _ in }
            ),
            budgets: Binding(
                get: { budgetViewModel.budgets },
                set: { _ in }
            ),
            insights: Binding(
                get: { insightViewModel.insights },
                set: { _ in }
            )
        )
    }
    
    // MARK: - Actions
    
    private func animateEntrance() {
        withAnimation(.easeIn(duration: Timing.animationDuration)) {
            animationScale = Layout.finalScale
            animationOpacity = Layout.finalOpacity
        }
    }
    
    private func loadData() async {
        // Start loading animation immediately
        animateEntrance()
        
        let totalTasks = 4.0
        
        // Create a task group to run loading and timer in parallel
        await withTaskGroup(of: Void.self) { group in
            // Task 1: Load all data sequentially with progress tracking
            group.addTask {
                // Categories
                await self.updateProgress(0.0, message: "Loading categories...")
                await self.categoryViewModel.loadCategories()
                
                // Budgets
                await self.updateProgress(0.25, message: "Loading budgets...")
                await self.budgetViewModel.loadBudgets()
                
                // Transactions
                await self.updateProgress(0.50, message: "Loading transactions...")
                await self.transactionViewModel.loadTransactions()
                
                // Insights
                await self.updateProgress(0.75, message: "Loading insights...")
                await self.insightViewModel.loadInsights()
                
                await self.updateProgress(1.0, message: "Ready!")
            }
            
            // Task 2: Ensure minimum display time
            group.addTask {
                try? await Task.sleep(nanoseconds: UInt64(Timing.minimumDisplayTime * 1_000_000_000))
            }
            
            // Wait for both tasks to complete
            await group.waitForAll()
        }
        
        // Both data loading AND minimum time are done
        // Now transition smoothly to main view
        await MainActor.run {
            withAnimation(.easeInOut(duration: Timing.transitionDuration)) {
                showMainView = true
            }
        }
    }
    
    @MainActor
    private func updateProgress(_ progress: Double, message: String) {
        loadingProgress = progress
        loadingMessage = message
    }
}

// MARK: - Preview

#Preview("Splash Screen") {
    SplashScreenView()
}
