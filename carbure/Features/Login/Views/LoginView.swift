//
//  LoginView.swift
//  carbure
//
//  Created by Ludovic Toinel on 09/12/2023.
//

import SwiftUI

struct LoginView: View {

    // MARK: - Properties

    @EnvironmentObject private var viewModel: LoginViewModel
    @FocusState private var focusedField: Field?
    /// The gear button replaces the credentials with the server URL, also shown while the URL needs fixing.
    @State private var showsServerSettings = false

    // MARK: - Types

    private enum Field: Hashable {
        case serverURL
        case username
        case password
    }

    // MARK: - Constants

    private enum Timing {
        /// Pause before the automatic Face ID prompt, once the screen is shown.
        static let biometricDelay: Duration = .milliseconds(500)
        /// Colour change of the sign-in button when the form becomes valid.
        static let validityAnimation: Double = 0.2
    }

    private enum Layout {
        static let biometricIconSize: CGFloat = 32
        static let fieldSpacing: CGFloat = 16
        static let fieldPadding: CGFloat = 16
        static let fieldLabelSpacing: CGFloat = 6
        static let cornerRadius: CGFloat = 12
        static let buttonTopPadding: CGFloat = 8
        static let biometricButtonSize: CGFloat = 60
        static let biometricButtonOpacity: Double = 0.8
        static let biometricShadowOpacity: Double = 0.2
        static let biometricShadowRadius: CGFloat = 5
        static let biometricShadowY: CGFloat = 3
        static let biometricSectionSpacing: CGFloat = 16
        static let biometricLabelSpacing: CGFloat = 8
        static let biometricTopPadding: CGFloat = 24
        static let separatorOpacity: Double = 0.3
        static let separatorTextOpacity: Double = 0.7
        static let topPadding: CGFloat = 80
        static let formTopPadding: CGFloat = 40
        static let bottomSpacerMinLength: CGFloat = 40
        static let horizontalPadding: CGFloat = 24
        /// The screen ignores the safe area (the reported bottom inset is 0), so this
        /// keeps the button clear of the home indicator on its own.
        static let demoBottomPadding: CGFloat = 48
        static let settingsButtonSize: CGFloat = 44
        static let settingsButtonPadding: CGFloat = 12
        static let serverButtonSpacing: CGFloat = 12
    }

    private enum Strings {
        static let recoveryDoneHint = NSLocalizedString("Opens the app", comment: "Recovery codes kept accessibility hint")
        static let appName = NSLocalizedString("Carbure", comment: "App name")
        static let subtitle = NSLocalizedString("Sign in to access your finances", comment: "Login subtitle")
        static let username = NSLocalizedString("Username", comment: "Username field label")
        static let usernamePlaceholder = NSLocalizedString("Enter your username", comment: "Username placeholder")
        static let password = NSLocalizedString("Password", comment: "Password field label")
        static let passwordPlaceholder = NSLocalizedString("Enter your password", comment: "Password placeholder")
        static let login = NSLocalizedString("Sign In", comment: "Login button")
        static let loginHint = NSLocalizedString("Signs in with your username and password", comment: "Login button accessibility hint")
        static let loggingIn = NSLocalizedString("Signing in...", comment: "Loading state")
        static let orUse = NSLocalizedString("or use", comment: "Biometric separator text")
        static let biometricHint = NSLocalizedString("Use Face ID or Touch ID to quickly sign in to Carbure", comment: "Biometric auth description")
        static let dismissError = NSLocalizedString("OK", comment: "Error alert dismiss button")
        static let serverSettings = NSLocalizedString("Server settings", comment: "Login gear button showing the server URL field")
        static let serverSettingsHint = NSLocalizedString("Shows the server URL instead of the username and password", comment: "Login gear button accessibility hint")
        static let testServer = NSLocalizedString("Test", comment: "Button checking that the server URL answers")
        static let testServerHint = NSLocalizedString("Checks that the server answers", comment: "Test server button accessibility hint")
        static let testingServer = NSLocalizedString("Testing...", comment: "Server test in progress")
        static let serverDone = NSLocalizedString("OK", comment: "Button going back from the server URL to the login form")
        static let serverDoneHint = NSLocalizedString("Goes back to the username and password", comment: "Server OK button accessibility hint")
    }

    // MARK: - Computed Properties

    private var isServerSettingsVisible: Bool {
        showsServerSettings || !viewModel.isServerURLValid
    }

    /// Shows the second step of a two-factor login; swiping it down gives up the login.
    private var mfaPresented: Binding<Bool> {
        Binding(
            get: { viewModel.mfaChallenge != nil },
            set: { isPresented in
                if !isPresented, viewModel.mfaChallenge != nil { viewModel.cancelMfa() }
            }
        )
    }

    /// The two-factor sheet shows its own errors.
    private var errorPresented: Binding<Bool> {
        .constant(viewModel.hasError && viewModel.mfaChallenge == nil)
    }

    // MARK: - Body

    var body: some View {
        GeometryReader { geometry in
            scrollContent(in: geometry)
        }
        .background(LoginBackground())
        .ignoresSafeArea()
        .overlay(alignment: .topTrailing) { serverSettingsButton.padding(.trailing, Layout.settingsButtonPadding) }
        .sheet(isPresented: mfaPresented) { mfaSheet }
        .sheet(isPresented: .constant(viewModel.hasRecoveryCodes)) {
            RecoveryCodesView(codes: viewModel.recoveryCodes, doneHint: Strings.recoveryDoneHint, onDone: viewModel.acknowledgeRecoveryCodes)
        }
        .alert(Strings.appName, isPresented: errorPresented) {
            Button(Strings.dismissError) { viewModel.clearError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .task { await startBiometricLogin() }
    }

    // MARK: - View Components

    private func scrollContent(in geometry: GeometryProxy) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                LoginHeader(subtitle: Strings.subtitle)
                    .padding(.top, geometry.safeAreaInsets.top + Layout.topPadding)

                formSection
                    .padding(.top, Layout.formTopPadding)

                if viewModel.canUseBiometricLogin && !isServerSettingsVisible {
                    biometricSection
                        .padding(.top, Layout.biometricTopPadding)
                }

                Spacer(minLength: Layout.bottomSpacerMinLength)

                // Kept at the bottom and small: the sign-in form is the main path.
                DemoButton(isDisabled: viewModel.isLoading) {
                    focusedField = nil
                    Task { await viewModel.startDemo() }
                }
                    .padding(.bottom, Layout.demoBottomPadding)
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .frame(minHeight: geometry.size.height)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    @ViewBuilder
    private var mfaSheet: some View {
        if let challenge = viewModel.mfaChallenge {
            MfaView(challenge: challenge)
        }
    }

    private var formSection: some View {
        VStack(spacing: Layout.fieldSpacing) {
            if isServerSettingsVisible {
                serverSettingsBlock
                    .transition(.opacity)
            } else {
                credentialsBlock

                loginButton
                    .padding(.top, Layout.buttonTopPadding)
            }
        }
        .loginCard()
    }

    private var credentialsBlock: some View {
        VStack(spacing: 0) {
            usernameField
                .padding(Layout.fieldPadding)

            Divider()
                .padding(.horizontal, Layout.fieldPadding)

            passwordField
                .padding(Layout.fieldPadding)
        }
        .background(
            RoundedRectangle(cornerRadius: Layout.cornerRadius)
                .fill(Color(.systemBackground))
        )
    }

    private var usernameField: some View {
        VStack(alignment: .leading, spacing: Layout.fieldLabelSpacing) {
            LoginFieldLabel(text: Strings.username, icon: "person.fill")

            TextField(Strings.usernamePlaceholder, text: $viewModel.username)
                .textFieldStyle(.plain)
                .autocapitalization(.none)
                .autocorrectionDisabled()
                .textContentType(.username)
                .focused($focusedField, equals: .username)
                .submitLabel(.next)
                .onSubmit { focusedField = .password }
                .accessibilityLabel(Strings.username)
                .accessibilityHint(Strings.usernamePlaceholder)
        }
    }

    private var passwordField: some View {
        VStack(alignment: .leading, spacing: Layout.fieldLabelSpacing) {
            LoginFieldLabel(text: Strings.password, icon: "lock.fill")

            SecureField(Strings.passwordPlaceholder, text: $viewModel.password)
                .textFieldStyle(.plain)
                .textContentType(.password)
                .focused($focusedField, equals: .password)
                .submitLabel(.go)
                .onSubmit {
                    if viewModel.isFormValid {
                        Task { await viewModel.login() }
                    }
                }
                .accessibilityLabel(Strings.password)
                .accessibilityHint(Strings.passwordPlaceholder)
        }
    }

    private var serverSettingsButton: some View {
        Button {
            if isServerSettingsVisible {
                closeServerSettings()
            } else {
                withAnimation(.easeInOut) { showsServerSettings = true }
                focusedField = .serverURL
            }
        } label: {
            Image(systemName: "gearshape.fill")
                .font(Typography.headline)
                .foregroundStyle(.white)
                .frame(width: Layout.settingsButtonSize, height: Layout.settingsButtonSize)
        }
        .accessibilityLabel(Strings.serverSettings)
        .accessibilityHint(Strings.serverSettingsHint)
        .accessibilityAddTraits(isServerSettingsVisible ? .isSelected : [])
    }

    private var serverSettingsBlock: some View {
        VStack(spacing: Layout.fieldSpacing) {
            ServerURLField(url: $viewModel.serverURL) { Task { await viewModel.testServer() } }
                .focused($focusedField, equals: .serverURL)

            ServerCheckStatus(check: viewModel.serverCheck)

            HStack(spacing: Layout.serverButtonSpacing) {
                testServerButton
                serverDoneButton
            }
            .padding(.top, Layout.buttonTopPadding)

            InstallationHelp()
        }
    }

    private var testServerButton: some View {
        Button {
            focusedField = nil
            Task { await viewModel.testServer() }
        } label: {
            LoginActionLabel(
                foreground: viewModel.isServerURLValid ? Color.pink : Color.gray,
                fill: Color(.systemBackground)
            ) {
                if viewModel.serverCheck == .checking {
                    ProgressView()
                        .tint(.pink)
                    Text(Strings.testingServer)
                } else {
                    Image(systemName: "network")
                    Text(Strings.testServer)
                }
            }
        }
        .disabled(!viewModel.isServerURLValid || viewModel.serverCheck == .checking)
        .accessibilityLabel(viewModel.serverCheck == .checking ? Strings.testingServer : Strings.testServer)
        .accessibilityHint(Strings.testServerHint)
    }

    private var serverDoneButton: some View {
        Button {
            closeServerSettings()
        } label: {
            LoginActionLabel(
                foreground: .white,
                fill: viewModel.isServerURLValid ? Color.pink : Color.gray
            ) {
                Image(systemName: "checkmark.circle.fill")
                Text(Strings.serverDone)
            }
        }
        .disabled(!viewModel.isServerURLValid)
        .accessibilityLabel(Strings.serverDone)
        .accessibilityHint(Strings.serverDoneHint)
    }

    private var loginButton: some View {
        Button {
            focusedField = nil
            Task { await viewModel.login() }
        } label: {
            LoginActionLabel(
                foreground: .white,
                fill: viewModel.isFormValid ? Color.pink : Color.gray
            ) {
                if viewModel.isLoading {
                    ProgressView()
                        .tint(.white)
                    Text(Strings.loggingIn)
                } else {
                    Image(systemName: "arrow.right.circle.fill")
                    Text(Strings.login)
                }
            }
        }
        .disabled(!viewModel.isFormValid || viewModel.isLoading)
        .animation(.easeInOut(duration: Timing.validityAnimation), value: viewModel.isFormValid)
        .accessibilityLabel(viewModel.isLoading ? Strings.loggingIn : Strings.login)
        .accessibilityHint(Strings.loginHint)
    }

    private var biometricSection: some View {
        VStack(spacing: Layout.biometricSectionSpacing) {
            biometricSeparator
            biometricButton
        }
    }

    private var biometricSeparator: some View {
        HStack {
            separatorLine

            Text(Strings.orUse)
                .font(Typography.caption)
                .foregroundStyle(.white.opacity(Layout.separatorTextOpacity))

            separatorLine
        }
    }

    private var separatorLine: some View {
        Rectangle()
            .fill(Color.white.opacity(Layout.separatorOpacity))
            .frame(height: 1)
    }

    private var biometricButton: some View {
        Button {
            Task { await viewModel.loginWithBiometrics() }
        } label: {
            VStack(spacing: Layout.biometricLabelSpacing) {
                Image(systemName: viewModel.biometricType.iconName)
                    .font(.system(size: Layout.biometricIconSize))
                    .foregroundStyle(.white)
                    .frame(width: Layout.biometricButtonSize, height: Layout.biometricButtonSize)
                    .background(
                        Circle()
                            .fill(Color.pink.opacity(Layout.biometricButtonOpacity))
                    )
                    .shadow(
                        color: .black.opacity(Layout.biometricShadowOpacity),
                        radius: Layout.biometricShadowRadius,
                        x: 0,
                        y: Layout.biometricShadowY
                    )

                Text(viewModel.biometricType.displayName)
                    .font(Typography.caption)
                    .foregroundStyle(.white)
            }
        }
        .disabled(viewModel.isLoading)
        .accessibilityLabel(viewModel.biometricType.displayName)
        .accessibilityHint(Strings.biometricHint)
    }

    // MARK: - Actions

    /// Back to the credentials; an invalid URL keeps the server settings shown.
    private func closeServerSettings() {
        guard viewModel.isServerURLValid else { return }
        withAnimation(.easeInOut) { showsServerSettings = false }
        focusedField = viewModel.username.isEmpty ? .username : .password
    }

    /// Check the saved server, then ask for Face ID once the screen has settled, at launch
    /// only (not after a logout) and not on a server the app cannot work with.
    private func startBiometricLogin() async {
        guard await viewModel.checkServerCompatibility() else { return }
        guard viewModel.shouldStartBiometricLogin else { return }
        try? await Task.sleep(for: Timing.biometricDelay)
        guard viewModel.shouldStartBiometricLogin else { return }
        await viewModel.loginWithBiometrics()
    }
}

// MARK: - Preview

#Preview {
    LoginView()
        .environmentObject(LoginViewModel())
}

#Preview("Server URL") {
    let viewModel = LoginViewModel()
    // An URL to fix shows the server settings instead of the credentials.
    viewModel.serverURL = ""
    return LoginView()
        .environmentObject(viewModel)
}
