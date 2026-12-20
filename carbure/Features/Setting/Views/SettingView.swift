//
//  SettingView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI

struct SettingView: View {

    // MARK: - Properties

    @EnvironmentObject private var loginViewModel: LoginViewModel
    @StateObject private var viewModel = SettingViewModel()
    @AppStorage(ServerConfiguration.userDefaultsKey)
    private var serverURL: String = ServerConfiguration.defaultBaseURL
    @State private var editedURL: String = ""
    @State private var showSaveConfirmation = false
    @State private var isValidURL = true
    /// Server waiting for the user to confirm the change.
    @State private var pendingServerURL: String?
    @FocusState private var isURLFieldFocused: Bool

    // MARK: - Constants

    private enum Layout {
        static let iconWidth: CGFloat = 24
        static let rowSpacing: CGFloat = 12
        static let labelSpacing: CGFloat = 2
        static let sectionSpacing: CGFloat = 4
        static let fieldVerticalPadding: CGFloat = 4
        static let statusDotSize: CGFloat = 10
        static let toastSpacing: CGFloat = 8
        static let toastHorizontalPadding: CGFloat = 16
        static let toastVerticalPadding: CGFloat = 12
        static let toastBottomPadding: CGFloat = 20
        static let toastShadowRadius: CGFloat = 8
        static let toastShadowOpacity: Double = 0.1
        static let toastShadowOffset: CGFloat = 4
        static let progressScale: CGFloat = 0.8
    }

    private enum Timing {
        static let springResponse: Double = 0.3
        static let springDamping: Double = 0.7
        static let toastDuration: Double = 2
    }

    private enum Strings {
        static let title = NSLocalizedString("Settings", comment: "Settings screen title")
        static let pushUnavailableOnServer = NSLocalizedString(
            "Push unavailable: the administrator has not configured the push notification service.",
            comment: "Push notifications unavailable"
        )
        static let serverSection = NSLocalizedString("Server Configuration", comment: "Server section title")
        static let serverURL = NSLocalizedString("Server URL", comment: "Server URL label")
        static let serverURLPlaceholder = NSLocalizedString("https://api.example.com/", comment: "Server URL placeholder")
        static let serverURLHint = NSLocalizedString("Enter the URL of your Carbure API server", comment: "Server URL field accessibility hint")
        static let serverDescription = NSLocalizedString("Enter the URL of your Carbure API server. Changes are saved automatically.", comment: "Server URL description")
        static let testServer = NSLocalizedString("Test the connection", comment: "Button checking that the server works with the app")
        static let testServerHint = NSLocalizedString("Checks that the server answers", comment: "Test server button accessibility hint")
        static let testingServer = NSLocalizedString("Testing...", comment: "Server test in progress")
        static let invalidURL = NSLocalizedString("Please enter a valid URL", comment: "Invalid URL error message")
        static let saved = NSLocalizedString("Settings saved", comment: "Saved confirmation")
        static let resetTitle = NSLocalizedString("Reset", comment: "Reset section title")
        static let resetToDefault = NSLocalizedString("Reset to Default", comment: "Reset to default button")
        static let resetDescription = NSLocalizedString("Restore the default server URL", comment: "Reset description")
        static let currentServer = NSLocalizedString("Current Server", comment: "Current server label")
        static let securitySection = NSLocalizedString("Security", comment: "Security section title")
        static let biometricAuth = NSLocalizedString("Biometric Authentication", comment: "Biometric auth toggle label")
        static let biometricDescription = NSLocalizedString("Use Face ID or Touch ID to quickly sign in to Carbure", comment: "Biometric auth description")
        static let biometricNotAvailable = NSLocalizedString("Biometric authentication is not available on this device", comment: "Biometric not available message")
        static let notificationsSection = NSLocalizedString("Notifications", comment: "Notifications section title")
        static let testPush = NSLocalizedString("Test Push Notification", comment: "Test push button")
        static let testPushDescription = NSLocalizedString("Send a test notification to this device", comment: "Test push description")
        static let sending = NSLocalizedString("Sending...", comment: "Sending status")
        static let pushSent = NSLocalizedString("Notification sent!", comment: "Push sent confirmation")
        static let pushFailed = NSLocalizedString("Failed to send notification", comment: "Push failed message")
        static let pushNotAvailable = NSLocalizedString("Push notifications not available", comment: "Push not available message")
        static let pushNotAvailableDescription = NSLocalizedString("Enable notifications in Settings to test push", comment: "Push not available description")
        static let saveChanges = NSLocalizedString("Save Changes", comment: "Save server settings button")
        static let saveChangesHint = NSLocalizedString("Saves the new server URL", comment: "Save server settings button accessibility hint")
        static let changeServerTitle = NSLocalizedString("Change server?", comment: "Server change confirmation title")
        static let changeServerMessage = NSLocalizedString("You will be signed out and the saved password will be forgotten. Your username and password will then be sent to %@.", comment: "Server change confirmation message, with the host of the new server")
        static let changeServerConfirm = NSLocalizedString("Change server", comment: "Server change confirmation button")
        static let cancel = NSLocalizedString("Cancel", comment: "Cancel button")
    }

    // MARK: - Computed Properties

    private var hasChanges: Bool {
        editedURL != serverURL
    }

    private var canSave: Bool {
        hasChanges && isValidURL && !editedURL.isEmpty
    }

    private var hasDeviceToken: Bool {
        viewModel.hasDeviceToken
    }

    private var isConfirmingServer: Binding<Bool> {
        Binding(get: { pendingServerURL != nil }, set: { if !$0 { pendingServerURL = nil } })
    }

    private var biometricEnabled: Binding<Bool> {
        Binding(
            get: { loginViewModel.isBiometricEnabled },
            set: { newValue in
                if newValue {
                    loginViewModel.enableBiometricAuth()
                } else {
                    loginViewModel.disableBiometricAuth()
                }
            }
        )
    }

    /// Spoken after the test push button title: the sending state or the last result.
    private var pushStatusText: String {
        if viewModel.isSendingPush { return Strings.sending }
        switch viewModel.pushTestResult {
        case .success: return Strings.pushSent
        case .failure(let message): return message
        case nil: return ""
        }
    }

    // MARK: - Body

    var body: some View {
        settingsList
            .listStyle(.insetGrouped)
            .navigationTitle(Strings.title)
            .navigationBarTitleDisplayMode(.large)
            .onAppear { editedURL = serverURL }
            .task { await viewModel.loadServerPush() }
            .overlay(alignment: .bottom) { saveConfirmationOverlay }
            .alert(Strings.changeServerTitle, isPresented: isConfirmingServer, presenting: pendingServerURL) { url in
                Button(Strings.changeServerConfirm, role: .destructive) { applyServer(url) }
                Button(Strings.cancel, role: .cancel) { editedURL = serverURL }
            } message: { url in
                Text(String(format: Strings.changeServerMessage, URL(string: url)?.host ?? url))
            }
    }

    // MARK: - View Components

    private var settingsList: some View {
        List {
            serverSection
            biometricSection
            notificationsSection
            resetSection
        }
    }

    @ViewBuilder
    private var saveConfirmationOverlay: some View {
        if showSaveConfirmation {
            savedConfirmationView
        }
    }

    private var serverSection: some View {
        Section {
            VStack(alignment: .leading, spacing: Layout.rowSpacing) {
                // URL input field
                HStack {
                    Image(systemName: "server.rack")
                        .font(Typography.settingBody)
                        .foregroundStyle(.blue)
                        .frame(width: Layout.iconWidth)

                    TextField(Strings.serverURLPlaceholder, text: $editedURL)
                        .textFieldStyle(.plain)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .textContentType(.URL)
                        .focused($isURLFieldFocused)
                        .onChange(of: editedURL) { _, newValue in
                            validateURL(newValue)
                            viewModel.clearServerCheck()
                        }
                        .onSubmit {
                            saveIfValid()
                        }
                        .accessibilityLabel(Strings.serverURL)
                        .accessibilityHint(Strings.serverURLHint)

                    // The address in the field is the one in use
                    if isCurrentServer {
                        Circle()
                            .fill(.green)
                            .frame(width: Layout.statusDotSize, height: Layout.statusDotSize)
                            .accessibilityLabel(Strings.currentServer)
                    }
                }
                .padding(.vertical, Layout.fieldVerticalPadding)

                // Validation error
                if !isValidURL && !editedURL.isEmpty {
                    Label(Strings.invalidURL, systemImage: "exclamationmark.triangle.fill")
                        .font(Typography.caption)
                        .foregroundStyle(.red)
                }

                InsecureServerWarning(url: editedURL)
                ServerCheckStatus(check: viewModel.serverCheck)
            }

            if isValidURL && !editedURL.isEmpty {
                testServerButton
            }

            // Save button
            if canSave {
                Button {
                    saveSettings()
                } label: {
                    HStack {
                        Spacer()
                        Label(Strings.saveChanges, systemImage: "checkmark.circle.fill")
                            .fontWeight(.semibold)
                        Spacer()
                    }
                }
                .tint(.blue)
                .accessibilityLabel(Strings.saveChanges)
                .accessibilityHint(Strings.saveChangesHint)
            }
        } header: {
            Text(Strings.serverSection)
        } footer: {
            VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                Text(Strings.serverDescription)
                // While another address is typed, the one in use stays in sight
                if !isCurrentServer {
                    VStack(alignment: .leading) {
                        Text(Strings.currentServer).fontWeight(.semibold)
                        Text(serverURL).lineLimit(1).truncationMode(.middle)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    /// The field holds the address of the server in use.
    private var isCurrentServer: Bool { !hasChanges }

    private var testServerButton: some View {
        let isChecking = viewModel.serverCheck == .checking
        return Button {
            isURLFieldFocused = false
            Task { await viewModel.testServer(editedURL) }
        } label: {
            HStack(spacing: Layout.rowSpacing) {
                Image(systemName: "network")
                    .font(Typography.settingBody)
                    .frame(width: Layout.iconWidth)

                Text(isChecking ? Strings.testingServer : Strings.testServer)

                Spacer()

                if isChecking {
                    ProgressView()
                        .scaleEffect(Layout.progressScale)
                }
            }
        }
        .tint(.blue)
        .disabled(isChecking)
        .accessibilityLabel(isChecking ? Strings.testingServer : Strings.testServer)
        .accessibilityHint(Strings.testServerHint)
    }

    private var biometricSection: some View {
        Section {
            if loginViewModel.isBiometricAvailable {
                biometricToggle
            } else {
                HStack(spacing: Layout.rowSpacing) {
                    Image(systemName: "faceid")
                        .font(Typography.settingBody)
                        .foregroundStyle(.secondary)
                        .frame(width: Layout.iconWidth)

                    Text(Strings.biometricNotAvailable)
                        .font(Typography.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text(Strings.securitySection)
        } footer: {
            if loginViewModel.isBiometricAvailable {
                Text(Strings.biometricDescription)
            }
        }
    }

    private var biometricToggle: some View {
        Toggle(isOn: biometricEnabled) {
            HStack(spacing: Layout.rowSpacing) {
                Image(systemName: loginViewModel.biometricType.iconName)
                    .font(Typography.settingBody)
                    .foregroundStyle(.blue)
                    .frame(width: Layout.iconWidth)

                VStack(alignment: .leading, spacing: Layout.labelSpacing) {
                    Text(loginViewModel.biometricType.displayName)
                        .font(Typography.body)

                    Text(Strings.biometricAuth)
                        .font(Typography.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .tint(.pink)
        .accessibilityLabel(loginViewModel.biometricType.displayName)
        .accessibilityHint(Strings.biometricDescription)
    }

    private var notificationsSection: some View {
        Section {
            if hasDeviceToken {
                testPushButton
            } else {
                HStack(spacing: Layout.rowSpacing) {
                    Image(systemName: "bell.slash.fill")
                        .font(Typography.settingBody)
                        .foregroundStyle(.secondary)
                        .frame(width: Layout.iconWidth)

                    Text(Strings.pushNotAvailable)
                        .font(Typography.body)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text(Strings.notificationsSection)
        } footer: {
            if !hasDeviceToken {
                Text(Strings.pushNotAvailableDescription)
            } else if serverSendsPush {
                Text(Strings.testPushDescription)
            } else {
                Text(Strings.pushUnavailableOnServer)
            }
        }
    }

    /// The test is offered unless the server is known not to send push notifications.
    private var serverSendsPush: Bool { viewModel.serverPushAvailable != false }

    private var testPushButton: some View {
        Button {
            Task {
                await viewModel.sendTestPushNotification()
            }
        } label: {
            HStack(spacing: Layout.rowSpacing) {
                Image(systemName: "bell.badge.fill")
                    .font(Typography.settingBody)
                    .foregroundStyle(serverSendsPush ? .orange : .secondary)
                    .frame(width: Layout.iconWidth)

                VStack(alignment: .leading, spacing: Layout.labelSpacing) {
                    Text(Strings.testPush)
                        .font(Typography.body)
                        .foregroundStyle(serverSendsPush ? .primary : .secondary)

                    pushStatusLabel
                }

                Spacer()

                if viewModel.isSendingPush {
                    ProgressView()
                        .scaleEffect(Layout.progressScale)
                }
            }
        }
        .disabled(viewModel.isSendingPush || !serverSendsPush)
        .onChange(of: viewModel.pushTestResult) { _, result in
            guard result == .success else { return }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        .accessibilityLabel(Strings.testPush)
        .accessibilityValue(pushStatusText)
        .accessibilityHint(Strings.testPushDescription)
    }

    @ViewBuilder
    private var pushStatusLabel: some View {
        if viewModel.isSendingPush {
            Text(Strings.sending)
                .font(Typography.caption)
                .foregroundStyle(.secondary)
        } else if let result = viewModel.pushTestResult {
            switch result {
            case .success:
                Text(Strings.pushSent)
                    .font(Typography.caption)
                    .foregroundStyle(.green)
            case .failure(let message):
                Text(message)
                    .font(Typography.caption)
                    .foregroundStyle(.red)
            }
        }
    }

    private var resetSection: some View {
        Section {
            Button(role: .destructive) {
                resetToDefault()
            } label: {
                HStack {
                    Image(systemName: "arrow.counterclockwise")
                    Text(Strings.resetToDefault)
                }
            }
            .disabled(serverURL == ServerConfiguration.defaultBaseURL)
            .accessibilityLabel(Strings.resetToDefault)
            .accessibilityHint(Strings.resetDescription)
        } footer: {
            Text(Strings.resetDescription)
        }
    }

    private var savedConfirmationView: some View {
        HStack(spacing: Layout.toastSpacing) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
            Text(Strings.saved)
                .font(Typography.subheadline)
                .fontWeight(.medium)
        }
        .padding(.horizontal, Layout.toastHorizontalPadding)
        .padding(.vertical, Layout.toastVerticalPadding)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .shadow(
                    color: .black.opacity(Layout.toastShadowOpacity),
                    radius: Layout.toastShadowRadius,
                    x: 0,
                    y: Layout.toastShadowOffset
                )
        )
        .padding(.bottom, Layout.toastBottomPadding)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .onAppear {
            // Haptic feedback
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)

            // Auto-hide after delay
            DispatchQueue.main.asyncAfter(deadline: .now() + Timing.toastDuration) {
                withAnimation(.easeOut) {
                    showSaveConfirmation = false
                }
            }
        }
    }

    // MARK: - Actions

    private func validateURL(_ urlString: String) {
        guard !urlString.isEmpty else {
            isValidURL = false
            return
        }

        isValidURL = ServerConfiguration.isValidServerURL(urlString)
    }

    private func saveIfValid() {
        if canSave {
            saveSettings()
        }
    }

    private func saveSettings() {
        isURLFieldFocused = false
        requestServer(editedURL)
    }

    private func resetToDefault() {
        isValidURL = true
        requestServer(ServerConfiguration.defaultBaseURL)
    }

    /// Ask before using another server: the session and the saved password belong to this one.
    private func requestServer(_ url: String) {
        if ServerConfiguration.normalized(url) == ServerConfiguration.baseURL {
            applyServer(url)
        } else {
            pendingServerURL = url
        }
    }

    private func applyServer(_ url: String) {
        loginViewModel.changeServer(to: url)
        editedURL = url
        // The previous result was about the previous server.
        viewModel.clearPushTestResult()

        withAnimation(.spring(response: Timing.springResponse, dampingFraction: Timing.springDamping)) {
            showSaveConfirmation = true
        }
    }

}

// MARK: - Preview

#Preview {
    NavigationStack {
        SettingView()
            .environmentObject(LoginViewModel())
    }
}
