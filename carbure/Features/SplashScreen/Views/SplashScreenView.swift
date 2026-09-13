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
    @State private var loadFailed = false
    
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
    
    private enum Strings {
        static var appName: String { NSLocalizedString("Carbure", comment: "App name") }
        static var loadingCategories: String { NSLocalizedString("Loading categories", comment: "Splash loading step") }
        static var loadingBudgets: String { NSLocalizedString("Loading budgets", comment: "Splash loading step") }
        static var loadingTransactions: String { NSLocalizedString("Loading transactions", comment: "Splash loading step") }
        static var loadingInsights: String { NSLocalizedString("Loading insights", comment: "Splash loading step") }
        static var loadFailed: String { NSLocalizedString("Unable to load your data", comment: "Splash loading failure message") }
        static var retry: String { NSLocalizedString("Retry", comment: "Retry button") }
        static var footer: String { NSLocalizedString("Made with ❤️ by Ludo & Sterenn", comment: "Footer credit") }
        static func version(_ v: String) -> String { String(format: NSLocalizedString("Version v%@", comment: "Version format"), v) }
        static func build(_ b: String) -> String { String(format: NSLocalizedString("Build %@", comment: "Build format"), b) }
        static var loadingData: String { NSLocalizedString("Loading data", comment: "Accessibility label for loading data") }
        static func loadingProgress(_ percent: Int) -> String { String(format: NSLocalizedString("Loading progress: %d%%", comment: "Loading progress percent format"), percent) }
    }
    
    private enum Loading {
        /// Number of datasets fetched before the main view is shown.
        static let totalSteps: Double = 4
    }

    private enum Timing {
        static let animationDuration: Double = 1.2
        static let transitionDuration: Double = 0.4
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
            if loadFailed {
                failureView
            } else {
                loaderView
            }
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
        Group {
            if let uiImage = UIImage(named: AppData.icon()) {
                Image(uiImage: uiImage)
                    .resizable()
            } else {
                Image(systemName: "app.fill")
                    .resizable()
            }
        }
        .frame(width: Layout.iconSize, height: Layout.iconSize)
        .accessibilityLabel(NSLocalizedString("Carbure app icon", comment: "App icon accessibility label"))
        .accessibilityHidden(true)
    }
    
    private var appTitleView: some View {
        Text(Strings.appName)
            .font(Typography.splashTitle)
            .padding(Layout.titlePadding)
            .accessibilityAddTraits(.isHeader)
    }
    
    private var versionInfoView: some View {
        Text(versionText)
            .font(Typography.splashVersion)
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
                    .font(Typography.splashLoadingMessage)
                    .padding(.top, Layout.versionPadding)
                    .accessibilityLabel(loadingMessage)
            }
        }
        .padding(Layout.loaderPadding)
    }
    
    private var failureView: some View {
        VStack(spacing: Layout.titlePadding) {
            Text(Strings.loadFailed)
                .font(Typography.splashLoadingMessage)
                .multilineTextAlignment(.center)

            Button(Strings.retry) {
                Task { await loadData() }
            }
            .font(Typography.splashVersion)
            .buttonStyle(.borderedProminent)
            .tint(.white)
            .foregroundStyle(.pink)
            .accessibilityHint(NSLocalizedString("Tries loading your data again", comment: "Retry button accessibility hint"))
        }
        .padding(Layout.loaderPadding)
    }

    private var footerView: some View {
        VStack(spacing: Layout.versionPadding) {
            Text(Strings.footer)
                .font(Typography.splashFooter)
                .padding(Layout.versionPadding)
            
            Text(buildText)
                .font(Typography.splashBuild)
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
    
    /// First error reported by any of the loading steps, if any.
    private var loadError: Error? {
        categoryViewModel.error
            ?? budgetViewModel.error
            ?? transactionViewModel.error
            ?? insightViewModel.error
    }

    /// Loads every dataset the app needs, one step at a time so the progress bar and
    /// the step message actually reflect what is happening.
    ///
    /// This is the only place the initial data is fetched: `MainView` reloads on month
    /// change only, which is why it no longer repeats these requests on appear.
    private func loadData() async {
        loadFailed = false
        loadingProgress = 0
        let referenceDate = Date()

        loadingMessage = Strings.loadingCategories
        await categoryViewModel.loadCategories()
        advanceProgress(to: 1)

        loadingMessage = Strings.loadingBudgets
        await budgetViewModel.loadBudgets(for: referenceDate)
        advanceProgress(to: 2)

        loadingMessage = Strings.loadingTransactions
        await transactionViewModel.loadTransactions(for: referenceDate)
        advanceProgress(to: 3)

        loadingMessage = Strings.loadingInsights
        await insightViewModel.loadInsights(for: referenceDate)
        advanceProgress(to: 4)

        guard loadError == nil else {
            loadingMessage = ""
            loadFailed = true
            return
        }

        withAnimation { showMainView = true }
    }

    private func advanceProgress(to step: Double) {
        withAnimation { loadingProgress = step / Loading.totalSteps }
    }
}

// MARK: - Preview

#Preview("Splash Screen") {
    SplashScreenView()
}
