//
//  SplashScreenView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

/// Launch screen displayed while application data is loading.
struct SplashScreenView: View {
    // MARK: - Environment Objects (shared instances from App)
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
    @EnvironmentObject private var transactionViewModel: TransactionViewModel
    @EnvironmentObject private var budgetViewModel: BudgetViewModel
    @EnvironmentObject private var insightViewModel: InsightViewModel
    
    // MARK: - State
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
        static var appName: String { NSLocalizedString("Carbure", comment: "App name") }
        static var footer: String { NSLocalizedString("Made with 💖 by Ludo & Sterenn", comment: "Footer credit") }
        static func version(_ v: String) -> String { String(format: NSLocalizedString("Version v%@", comment: "Version format"), v) }
        static func build(_ b: String) -> String { String(format: NSLocalizedString("Build %@", comment: "Build format"), b) }
        static var loadingData: String { NSLocalizedString("Loading data", comment: "Accessibility label for loading data") }
        static func loadingProgress(_ percent: Int) -> String { String(format: NSLocalizedString("Loading progress: %d%%", comment: "Loading progress percent format"), percent) }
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
            .accessibilityLabel(NSLocalizedString("Carbure app icon", comment: "App icon accessibility label"))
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
                .accessibilityLabel(Strings.loadingData)
            
            // Progress bar
            ProgressView(value: loadingProgress, total: 1.0)
                .progressViewStyle(LinearProgressViewStyle(tint: .white))
                .frame(width: Layout.progressBarWidth)
                .padding(.top, Layout.versionPadding)
                .accessibilityLabel(Strings.loadingProgress(Int(loadingProgress * 100)))
            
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
        MainView()
            // ViewModels are already injected via @EnvironmentObject from CarbureApp
    }
    
    // MARK: - Actions
    
    private func animateEntrance() {
        withAnimation(.easeIn(duration: Timing.animationDuration)) {
            animationScale = Layout.finalScale
            animationOpacity = Layout.finalOpacity
        }
    }
    
    private func loadData() async {
        // Parallel structured loads
        async let categoriesTask: () = categoryViewModel.loadCategories()
        async let budgetsTask: () = budgetViewModel.loadBudgets(for: Date())
        async let transactionsTask: () = transactionViewModel.loadTransactions(for: Date())
        async let insightsTask: () = insightViewModel.loadInsights(for: Date())
        _ = await (categoriesTask, budgetsTask, transactionsTask, insightsTask)
        withAnimation { showMainView = true }
    }
}

// MARK: - Preview

#Preview("Splash Screen") {
    SplashScreenView()
}
