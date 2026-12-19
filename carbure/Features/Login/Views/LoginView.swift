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
        static let appIconSize: CGFloat = 80
        static let appIconCornerRadius: CGFloat = 18
        static let appIconShadowOpacity: Double = 0.2
        static let appIconShadowRadius: CGFloat = 10
        static let appIconShadowY: CGFloat = 5
        static let biometricIconSize: CGFloat = 32
        static let fieldSpacing: CGFloat = 16
        static let fieldPadding: CGFloat = 16
        static let fieldLabelSpacing: CGFloat = 6
        static let cornerRadius: CGFloat = 12
        static let buttonHeight: CGFloat = 50
        static let buttonContentSpacing: CGFloat = 8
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
        static let gradientMiddleOpacity: Double = 0.8
        static let headerSpacing: CGFloat = 16
        static let titleSpacing: CGFloat = 8
        static let subtitleOpacity: Double = 0.9
        static let formPadding: CGFloat = 24
        static let formCornerRadius: CGFloat = 24
        static let formShadowOpacity: Double = 0.1
        static let formShadowRadius: CGFloat = 20
        static let formShadowY: CGFloat = 10
        /// The screen ignores the safe area (the reported bottom inset is 0), so this
        /// keeps the button clear of the home indicator on its own.
        static let demoBottomPadding: CGFloat = 48
        static let demoHorizontalPadding: CGFloat = 14
        static let demoVerticalPadding: CGFloat = 8
        static let demoBackgroundOpacity: Double = 0.12
        static let installHelpSpacing: CGFloat = 4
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
        static let serverURLHint = NSLocalizedString("Enter the URL of your Carbure API server", comment: "Server URL field accessibility hint")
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
        static let tryDemo = NSLocalizedString("Try the demo", comment: "Demo mode button")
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
        static let serverRequired = NSLocalizedString("Carbure needs your own server, installed by you or someone close to you.", comment: "Login footer explaining that the app needs a Carbure server")
        static let installServer = NSLocalizedString("How to install a server", comment: "Link to the installation page of carbure.org")
        static let installServerHint = NSLocalizedString("Opens the installation guide on carbure.org", comment: "Install server link accessibility hint")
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

    /// The two-factor sheet shows its own errors.
    private var errorPresented: Binding<Bool> {
        .constant(viewModel.hasError && viewModel.mfaChallenge == nil)
    }

    // MARK: - Body

    var body: some View {
        GeometryReader { geometry in
            scrollContent(in: geometry)
        }
        .background(backgroundGradient)
        .ignoresSafeArea()
        .overlay(alignment: .topTrailing) { serverSettingsButton.padding(.trailing, Layout.settingsButtonPadding) }
        .sheet(isPresented: mfaPresented) { mfaSheet }
        .sheet(isPresented: .constant(viewModel.hasRecoveryCodes)) { RecoveryCodesView() }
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
                headerSection
                    .padding(.top, geometry.safeAreaInsets.top + Layout.topPadding)

                formSection
                    .padding(.top, Layout.formTopPadding)

                if viewModel.canUseBiometricLogin && !isServerSettingsVisible {
                    biometricSection
                        .padding(.top, Layout.biometricTopPadding)
                }

                Spacer(minLength: Layout.bottomSpacerMinLength)

                // Kept at the bottom and small: the sign-in form is the main path.
                demoSection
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

    private var backgroundGradient: some View {
        LinearGradient(
            colors: [Color.pink, Color.pink.opacity(Layout.gradientMiddleOpacity), Color(.systemBackground)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private var headerSection: some View {
        VStack(spacing: Layout.headerSpacing) {
            appIconView

            VStack(spacing: Layout.titleSpacing) {
                Text(Strings.welcome)
                    .font(Typography.largeTitle)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)

                Text(Strings.subtitle)
                    .font(Typography.subheadline)
                    .foregroundStyle(.white.opacity(Layout.subtitleOpacity))
                    // Longer translations wrap: keep the lines centred under the title
                    .multilineTextAlignment(.center)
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
        .clipShape(RoundedRectangle(cornerRadius: Layout.appIconCornerRadius))
        .shadow(
            color: .black.opacity(Layout.appIconShadowOpacity),
            radius: Layout.appIconShadowRadius,
            x: 0,
            y: Layout.appIconShadowY
        )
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
        .padding(Layout.formPadding)
        .background(
            RoundedRectangle(cornerRadius: Layout.formCornerRadius)
                .fill(.ultraThinMaterial)
                .shadow(
                    color: .black.opacity(Layout.formShadowOpacity),
                    radius: Layout.formShadowRadius,
                    x: 0,
                    y: Layout.formShadowY
                )
        )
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
            fieldLabel(Strings.username, icon: "person.fill")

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
            serverURLField

            serverCheckStatus

            HStack(spacing: Layout.serverButtonSpacing) {
                testServerButton
                serverDoneButton
            }
            .padding(.top, Layout.buttonTopPadding)

            installHelpSection
        }
    }

    private var serverURLField: some View {
        fieldContainer {
            VStack(alignment: .leading, spacing: Layout.fieldLabelSpacing) {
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
                    .accessibilityLabel(Strings.serverURL)
                    .accessibilityHint(Strings.serverURLHint)
            }
        }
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
        case .serverTooOld:
            serverStatusLabel(LoginError.serverTooOld.errorDescription ?? "", icon: "exclamationmark.triangle.fill", color: .orange)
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
            actionButtonLabel(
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
            actionButtonLabel(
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
            actionButtonLabel(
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

    /// Full-width rounded label shared by the sign-in, test and OK buttons.
    private func actionButtonLabel<Content: View>(
        foreground: Color,
        fill: Color,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: Layout.buttonContentSpacing) {
            content()
        }
        .font(Typography.headline)
        .foregroundStyle(foreground)
        .frame(maxWidth: .infinity)
        .frame(height: Layout.buttonHeight)
        .background(
            RoundedRectangle(cornerRadius: Layout.cornerRadius)
                .fill(fill)
        )
    }

    private func fieldContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(Layout.fieldPadding)
            .background(
                RoundedRectangle(cornerRadius: Layout.cornerRadius)
                    .fill(Color(.systemBackground))
            )
    }

    private func fieldLabel(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(Typography.caption)
            .fontWeight(.medium)
            .foregroundStyle(.secondary)
    }

    /// A small tinted capsule at the bottom of the screen, where the gradient has
    /// reached the system background, so pink text stays readable.
    private var demoSection: some View {
        Button {
            focusedField = nil
            Task { await viewModel.startDemo() }
        } label: {
            Label(Strings.tryDemo, systemImage: "play.circle.fill")
                // Bold: pink on its light tint reaches the 3:1 contrast of large text.
                .font(Typography.label.weight(.bold))
                .foregroundStyle(Color.pink)
                .padding(.horizontal, Layout.demoHorizontalPadding)
                .padding(.vertical, Layout.demoVerticalPadding)
                .background(Capsule().fill(Color.pink.opacity(Layout.demoBackgroundOpacity)))
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isLoading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Strings.tryDemo)
        .accessibilityHint(Strings.tryDemoHint)
        .accessibilityAddTraits(.isButton)
    }

    /// Under the server URL: tells the many users without a server that the app needs
    /// one, and how to install it.
    private var installHelpSection: some View {
        VStack(spacing: Layout.installHelpSpacing) {
            Text(Strings.serverRequired)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)

            Link(destination: CarbureWebsite.url(of: .installation)) {
                // Small pink text lacks contrast on the translucent form: only the icon
                // is pink, the underlined text keeps the primary colour.
                Label {
                    Text(Strings.installServer)
                        .fontWeight(.semibold)
                        .underline()
                } icon: {
                    Image(systemName: "arrow.up.right.square")
                        .foregroundStyle(Color.pink)
                }
            }
            .tint(.primary)
            .accessibilityLabel(Strings.installServer)
            .accessibilityHint(Strings.installServerHint)
        }
        .font(Typography.caption)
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
