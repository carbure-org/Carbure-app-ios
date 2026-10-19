//
//  LoginView.swift
//  carbure
//
//  Created by Ludovic Toinel on 09/12/2023.
//  Refactored: February 2026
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

    private enum Layout {
        static let appIconSize: CGFloat = 80
        static let biometricIconSize: CGFloat = 32
        static let fieldSpacing: CGFloat = 16
        static let cornerRadius: CGFloat = 12
        static let buttonHeight: CGFloat = 50
        static let biometricButtonSize: CGFloat = 60
        static let topPadding: CGFloat = 80
        static let demoTopPadding: CGFloat = 24
        static let demoSpacing: CGFloat = 4
        static let demoPadding: CGFloat = 14
        static let demoShadowOpacity: Double = 0.2
        static let demoShadowRadius: CGFloat = 5
        static let demoShadowY: CGFloat = 3
        static let settingsButtonSize: CGFloat = 44
        static let settingsButtonPadding: CGFloat = 12
        static let serverButtonSpacing: CGFloat = 12
        static let serverStatusSpacing: CGFloat = 6
    }

    private enum Strings {
        static let appName = NSLocalizedString("Carbure", comment: "App name")
        static let welcome = NSLocalizedString("Welcome", comment: "Welcome title")
        static let subtitle = NSLocalizedString("Sign in to access your finances", comment: "Login subtitle")
        static let serverURL = NSLocalizedString("Server URL", comment: "Server URL field label")
        static let serverPlaceholder = NSLocalizedString("https://api.example.com/", comment: "Server URL placeholder")
        static let username = NSLocalizedString("Username", comment: "Username field label")
        static let usernamePlaceholder = NSLocalizedString("Enter your username", comment: "Username placeholder")
        static let password = NSLocalizedString("Password", comment: "Password field label")
        static let passwordPlaceholder = NSLocalizedString("Enter your password", comment: "Password placeholder")
        static let login = NSLocalizedString("Sign In", comment: "Login button")
        static let loggingIn = NSLocalizedString("Signing in...", comment: "Loading state")
        static let orUse = NSLocalizedString("or use", comment: "Biometric separator text")
        static let dismissError = NSLocalizedString("OK", comment: "Error alert dismiss button")
        static let tryDemo = NSLocalizedString("Try the demo", comment: "Demo mode button")
        static let tryDemoDescription = NSLocalizedString("Explore Carbure with sample data on the demo server", comment: "Demo mode button description")
        static let tryDemoHint = NSLocalizedString("Opens the app with sample data", comment: "Demo mode button accessibility hint")
        static let serverSettings = NSLocalizedString("Server settings", comment: "Login gear button showing the server URL field")
        static let serverSettingsHint = NSLocalizedString("Shows the server URL instead of the username and password", comment: "Login gear button accessibility hint")
        static let testServer = NSLocalizedString("Test", comment: "Button checking that the server URL answers")
        static let testServerHint = NSLocalizedString("Checks that the server answers", comment: "Test server button accessibility hint")
        static let testingServer = NSLocalizedString("Testing...", comment: "Server test in progress")
        static let serverDone = NSLocalizedString("OK", comment: "Button going back from the server URL to the login form")
        static let serverDoneHint = NSLocalizedString("Goes back to the username and password", comment: "Server OK button accessibility hint")
        static let serverReachable = NSLocalizedString("Server reachable", comment: "Server test succeeded")
        static let serverReachableVersion = NSLocalizedString("Server reachable (version %@)", comment: "Server test succeeded, with the server version")
        static let serverUnreachable = NSLocalizedString("Unable to reach the server. Please check the URL", comment: "Server test failed")
        static let serverUpdateRequired = NSLocalizedString("This server needs a newer version of Carbure. Please update the app", comment: "App update required error")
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

    // MARK: - Body

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 0) {
                    headerSection
                        .padding(.top, geometry.safeAreaInsets.top + Layout.topPadding)

                    formSection
                        .padding(.top, 40)

                    if viewModel.canUseBiometricLogin && !isServerSettingsVisible {
                        biometricSection
                            .padding(.top, 24)
                    }

                    demoSection
                        .padding(.top, Layout.demoTopPadding)

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 24)
                .frame(minHeight: geometry.size.height)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(backgroundGradient)
        .ignoresSafeArea()
        .overlay(alignment: .topTrailing) {
            serverSettingsButton
                .padding(.trailing, Layout.settingsButtonPadding)
        }
        .sheet(isPresented: mfaPresented) {
            if let challenge = viewModel.mfaChallenge {
                MfaView(challenge: challenge)
            }
        }
        .sheet(isPresented: .constant(viewModel.hasRecoveryCodes)) {
            RecoveryCodesView()
        }
        .alert(Strings.appName, isPresented: .constant(viewModel.hasError && viewModel.mfaChallenge == nil)) {
            Button(Strings.dismissError) {
                viewModel.clearError()
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .onAppear {
            // Auto-trigger biometric if available
            if viewModel.canUseBiometricLogin {
                Task {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    // A server link opened with the app is confirmed first
                    guard viewModel.pendingServerLink == nil, viewModel.canUseBiometricLogin else { return }
                    await viewModel.loginWithBiometrics()
                }
            }
        }
    }

    // MARK: - View Components

    private var backgroundGradient: some View {
        LinearGradient(
            colors: [Color.pink, Color.pink.opacity(0.8), Color(.systemBackground)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private var headerSection: some View {
        VStack(spacing: 16) {
            appIconView

            VStack(spacing: 8) {
                Text(Strings.welcome)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)

                Text(Strings.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
            }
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
                    .foregroundStyle(.white)
            }
        }
        .frame(width: Layout.appIconSize, height: Layout.appIconSize)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
    }

    private var formSection: some View {
        VStack(spacing: Layout.fieldSpacing) {
            if isServerSettingsVisible {
                serverSettingsBlock
                    .transition(.opacity)
            } else {
                credentialsBlock

                loginButton
                    .padding(.top, 8)
            }
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.1), radius: 20, x: 0, y: 10)
        )
    }

    private var credentialsBlock: some View {
        VStack(spacing: 0) {
            // Username field
            VStack(alignment: .leading, spacing: 6) {
                fieldLabel(Strings.username, icon: "person.fill")

                TextField(Strings.usernamePlaceholder, text: $viewModel.username)
                    .textFieldStyle(.plain)
                    .autocapitalization(.none)
                    .autocorrectionDisabled()
                    .textContentType(.username)
                    .focused($focusedField, equals: .username)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .password }
            }
            .padding(16)

            Divider()
                .padding(.horizontal, 16)

            // Password field
            VStack(alignment: .leading, spacing: 6) {
                fieldLabel(Strings.password, icon: "lock.fill")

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
            }
            .padding(16)
        }
        .background(
            RoundedRectangle(cornerRadius: Layout.cornerRadius)
                .fill(Color(.systemBackground))
        )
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
            serverURLField

            serverCheckStatus

            HStack(spacing: Layout.serverButtonSpacing) {
                testServerButton
                serverDoneButton
            }
            .padding(.top, 8)
        }
    }

    private var serverURLField: some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldLabel(Strings.serverURL, icon: "server.rack")

            TextField(Strings.serverPlaceholder, text: $viewModel.serverURL)
                .textFieldStyle(.plain)
                .autocapitalization(.none)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .textContentType(.URL)
                .focused($focusedField, equals: .serverURL)
                .submitLabel(.done)
                .onSubmit { Task { await viewModel.testServer() } }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: Layout.cornerRadius)
                .fill(Color(.systemBackground))
        )
    }

    @ViewBuilder
    private var serverCheckStatus: some View {
        switch viewModel.serverCheck {
        case .idle, .checking:
            EmptyView()
        case .reachable(let version):
            serverStatusLabel(
                version.isEmpty ? Strings.serverReachable : String(format: Strings.serverReachableVersion, version),
                icon: "checkmark.circle.fill",
                color: .green
            )
        case .updateRequired:
            serverStatusLabel(Strings.serverUpdateRequired, icon: "exclamationmark.triangle.fill", color: .orange)
        case .unreachable:
            serverStatusLabel(Strings.serverUnreachable, icon: "xmark.circle.fill", color: .red)
        }
    }

    private func serverStatusLabel(_ text: String, icon: String, color: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Layout.serverStatusSpacing) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(text)
                .foregroundStyle(.primary)
            Spacer(minLength: 0)
        }
        .font(Typography.caption)
        .accessibilityElement(children: .combine)
    }

    private var testServerButton: some View {
        Button {
            focusedField = nil
            Task { await viewModel.testServer() }
        } label: {
            HStack(spacing: 8) {
                if viewModel.serverCheck == .checking {
                    ProgressView()
                        .tint(.pink)
                    Text(Strings.testingServer)
                } else {
                    Image(systemName: "network")
                    Text(Strings.testServer)
                }
            }
            .font(.headline)
            .foregroundStyle(viewModel.isServerURLValid ? Color.pink : Color.gray)
            .frame(maxWidth: .infinity)
            .frame(height: Layout.buttonHeight)
            .background(
                RoundedRectangle(cornerRadius: Layout.cornerRadius)
                    .fill(Color(.systemBackground))
            )
        }
        .disabled(!viewModel.isServerURLValid || viewModel.serverCheck == .checking)
        .accessibilityHint(Strings.testServerHint)
    }

    private var serverDoneButton: some View {
        Button {
            closeServerSettings()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                Text(Strings.serverDone)
            }
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: Layout.buttonHeight)
            .background(
                RoundedRectangle(cornerRadius: Layout.cornerRadius)
                    .fill(viewModel.isServerURLValid ? Color.pink : Color.gray)
            )
        }
        .disabled(!viewModel.isServerURLValid)
        .accessibilityHint(Strings.serverDoneHint)
    }

    private func fieldContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: Layout.cornerRadius)
                    .fill(Color(.systemBackground))
            )
    }

    private func fieldLabel(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.caption)
            .fontWeight(.medium)
            .foregroundStyle(.secondary)
    }

    private var loginButton: some View {
        Button {
            focusedField = nil
            Task { await viewModel.login() }
        } label: {
            HStack(spacing: 8) {
                if viewModel.isLoading {
                    ProgressView()
                        .tint(.white)
                    Text(Strings.loggingIn)
                } else {
                    Image(systemName: "arrow.right.circle.fill")
                    Text(Strings.login)
                }
            }
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: Layout.buttonHeight)
            .background(
                RoundedRectangle(cornerRadius: Layout.cornerRadius)
                    .fill(viewModel.isFormValid ? Color.pink : Color.gray)
            )
        }
        .disabled(!viewModel.isFormValid || viewModel.isLoading)
        .animation(.easeInOut(duration: 0.2), value: viewModel.isFormValid)
    }

    /// A filled card: the screen goes from pink to the system background, a bare link
    /// would be unreadable on one of them.
    private var demoSection: some View {
        Button {
            focusedField = nil
            Task { await viewModel.startDemo() }
        } label: {
            VStack(spacing: Layout.demoSpacing) {
                Label(Strings.tryDemo, systemImage: "play.circle.fill")
                    .font(Typography.headline)
                    .foregroundStyle(.white)

                Text(Strings.tryDemoDescription)
                    .font(Typography.caption)
                    .foregroundStyle(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
            }
            .padding(Layout.demoPadding)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: Layout.cornerRadius)
                    .fill(Color.pink)
            )
            .shadow(color: .black.opacity(Layout.demoShadowOpacity), radius: Layout.demoShadowRadius, y: Layout.demoShadowY)
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isLoading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Strings.tryDemo)
        .accessibilityHint(Strings.tryDemoHint)
        .accessibilityAddTraits(.isButton)
    }

    private var biometricSection: some View {
        VStack(spacing: 16) {
            // Separator
            HStack {
                Rectangle()
                    .fill(Color.white.opacity(0.3))
                    .frame(height: 1)

                Text(Strings.orUse)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))

                Rectangle()
                    .fill(Color.white.opacity(0.3))
                    .frame(height: 1)
            }

            // Biometric button
            Button {
                Task { await viewModel.loginWithBiometrics() }
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: viewModel.biometricType.iconName)
                        .font(.system(size: Layout.biometricIconSize))
                        .foregroundStyle(.white)
                        .frame(width: Layout.biometricButtonSize, height: Layout.biometricButtonSize)
                        .background(
                            Circle()
                                .fill(Color.pink.opacity(0.8))
                        )
                        .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 3)

                    Text(viewModel.biometricType.displayName)
                        .font(.caption)
                        .foregroundStyle(.white)
                }
            }
            .disabled(viewModel.isLoading)
        }
    }

    // MARK: - Actions

    /// Back to the credentials; an invalid URL keeps the server settings shown.
    private func closeServerSettings() {
        guard viewModel.isServerURLValid else { return }
        withAnimation(.easeInOut) { showsServerSettings = false }
        focusedField = viewModel.username.isEmpty ? .username : .password
    }
}

// MARK: - Preview

#Preview {
    LoginView()
        .environmentObject(LoginViewModel())
}
