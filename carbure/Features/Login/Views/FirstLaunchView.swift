//
//  FirstLaunchView.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import SwiftUI

/// Welcomes a new user, until a server is saved: Carbure needs their own server, or the demo.
struct FirstLaunchView: View {

    // MARK: - Properties

    @EnvironmentObject private var loginViewModel: LoginViewModel
    @StateObject private var viewModel = FirstLaunchViewModel()
    @FocusState private var isURLFocused: Bool

    // MARK: - Constants

    private enum Layout {
        static let topPadding: CGFloat = 80
        static let formTopPadding: CGFloat = 40
        static let fieldSpacing: CGFloat = 16
        static let horizontalPadding: CGFloat = 24
        static let bottomSpacerMinLength: CGFloat = 40
        /// The screen ignores the safe area, as the login does: clear of the home indicator.
        static let demoBottomPadding: CGFloat = 48
    }

    private enum Strings {
        static let appName = NSLocalizedString("Carbure", comment: "App name")
        static let message = NSLocalizedString(
            "Carbure is self-hosted: your data stays on your own server. Enter its address to get started.",
            comment: "First launch welcome message"
        )
        static let test = NSLocalizedString("Test the connection", comment: "Button checking that the server works with the app")
        static let testHint = NSLocalizedString("Checks that the server answers", comment: "Test server button accessibility hint")
        static let testing = NSLocalizedString("Testing...", comment: "Server test in progress")
        static let dismissError = NSLocalizedString("OK", comment: "Error alert dismiss button")
    }

    // MARK: - Body

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 0) {
                    LoginHeader(subtitle: Strings.message)
                        .padding(.top, geometry.safeAreaInsets.top + Layout.topPadding)

                    formSection
                        .padding(.top, Layout.formTopPadding)

                    Spacer(minLength: Layout.bottomSpacerMinLength)

                    DemoButton(isDisabled: loginViewModel.isLoading) {
                        isURLFocused = false
                        Task { await loginViewModel.startDemo() }
                    }
                    .padding(.bottom, Layout.demoBottomPadding)
                }
                .padding(.horizontal, Layout.horizontalPadding)
                .frame(minHeight: geometry.size.height)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(LoginBackground())
        .ignoresSafeArea()
        .alert(Strings.appName, isPresented: .constant(loginViewModel.hasError)) {
            Button(Strings.dismissError) { loginViewModel.clearError() }
        } message: {
            Text(loginViewModel.errorMessage ?? "")
        }
    }

    // MARK: - View Components

    private var formSection: some View {
        VStack(spacing: Layout.fieldSpacing) {
            ServerURLField(url: $viewModel.serverURL, onSubmit: testServer)
                .focused($isURLFocused)

            ServerCheckStatus(check: viewModel.serverCheck)

            testButton

            InstallationHelp()
        }
        .loginCard()
    }

    private var testButton: some View {
        let isChecking = viewModel.serverCheck == .checking
        return Button(action: testServer) {
            LoginActionLabel(foreground: .white, fill: viewModel.canTest ? Color.pink : Color.gray) {
                if isChecking {
                    ProgressView()
                        .tint(.white)
                    Text(Strings.testing)
                } else {
                    Image(systemName: "network")
                    Text(Strings.test)
                }
            }
        }
        .disabled(!viewModel.canTest || loginViewModel.isLoading)
        .accessibilityLabel(isChecking ? Strings.testing : Strings.test)
        .accessibilityHint(Strings.testHint)
    }

    // MARK: - Actions

    /// Test the typed server, saved once it works: the login then replaces this screen.
    private func testServer() {
        isURLFocused = false
        Task {
            guard let server = await viewModel.testServer(), !loginViewModel.isAuthenticated else { return }
            loginViewModel.changeServer(to: server)
        }
    }
}

// MARK: - Preview

#Preview {
    FirstLaunchView()
        .environmentObject(LoginViewModel())
}
