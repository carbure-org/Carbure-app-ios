//
//  SettingView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

// MARK: - Push Test Result

enum PushTestResult {
    case success
    case failure(String)
}

struct SettingView: View {

    // MARK: - Properties

    @EnvironmentObject private var loginViewModel: LoginViewModel
    @AppStorage("serverURL") private var serverURL: String = "http://192.168.2.2:3002/api/"
    @State private var editedURL: String = ""
    @State private var showSaveConfirmation = false
    @State private var isValidURL = true
    @State private var isSendingPush = false
    @State private var pushTestResult: PushTestResult?
    @FocusState private var isURLFieldFocused: Bool

    // MARK: - Constants

    private enum Layout {
        static let iconContainerSize: CGFloat = 36
    }

    private enum Strings {
        static let title = NSLocalizedString("Settings", comment: "Settings screen title")
        static let serverSection = NSLocalizedString("Server Configuration", comment: "Server section title")
        static let serverURL = NSLocalizedString("Server URL", comment: "Server URL label")
        static let serverURLPlaceholder = NSLocalizedString("https://api.example.com/", comment: "Server URL placeholder")
        static let serverDescription = NSLocalizedString("Enter the URL of your Carbure API server. Changes are saved automatically.", comment: "Server URL description")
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
    }

    private enum DefaultValues {
        static let serverURL = "http://192.168.2.2:3002/api/"
    }

    // MARK: - Computed Properties

    private var hasChanges: Bool {
        editedURL != serverURL
    }

    private var canSave: Bool {
        hasChanges && isValidURL && !editedURL.isEmpty
    }

    private var hasDeviceToken: Bool {
        DeviceService.shared.deviceToken != nil
    }

    // MARK: - Body

    var body: some View {
        List {
            serverSection
            currentServerSection
            biometricSection
            notificationsSection
            resetSection
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Strings.title)
        .navigationBarTitleDisplayMode(.large)
        .onAppear {
            editedURL = serverURL
        }
        .overlay(alignment: .bottom) {
            if showSaveConfirmation {
                savedConfirmationView
            }
        }
    }

    // MARK: - View Components

    private var serverSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                // URL input field
                HStack {
                    Image(systemName: "server.rack")
                        .font(.system(size: 20))
                        .foregroundStyle(.blue)
                        .frame(width: 24)

                    TextField(Strings.serverURLPlaceholder, text: $editedURL)
                        .textFieldStyle(.plain)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .textContentType(.URL)
                        .focused($isURLFieldFocused)
                        .onChange(of: editedURL) { _, newValue in
                            validateURL(newValue)
                        }
                        .onSubmit {
                            saveIfValid()
                        }
                }
                .padding(.vertical, 4)

                // Validation error
                if !isValidURL && !editedURL.isEmpty {
                    Label(Strings.invalidURL, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            // Save button
            if canSave {
                Button {
                    saveSettings()
                } label: {
                    HStack {
                        Spacer()
                        Label("Save Changes", systemImage: "checkmark.circle.fill")
                            .fontWeight(.semibold)
                        Spacer()
                    }
                }
                .tint(.blue)
            }
        } header: {
            Text(Strings.serverSection)
        } footer: {
            Text(Strings.serverDescription)
        }
    }

    private var currentServerSection: some View {
        Section {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Strings.currentServer)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text(serverURL)
                        .font(.footnote)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer()

                // Connection status indicator
                Circle()
                    .fill(.green)
                    .frame(width: 10, height: 10)
            }
        }
    }

    private var biometricSection: some View {
        Section {
            if loginViewModel.isBiometricAvailable {
                Toggle(isOn: Binding(
                    get: { loginViewModel.isBiometricEnabled },
                    set: { newValue in
                        if newValue {
                            loginViewModel.enableBiometricAuth()
                        } else {
                            loginViewModel.disableBiometricAuth()
                        }
                    }
                )) {
                    HStack(spacing: 12) {
                        Image(systemName: loginViewModel.biometricType.iconName)
                            .font(.system(size: 20))
                            .foregroundStyle(.blue)
                            .frame(width: 24)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(loginViewModel.biometricType.displayName)
                                .font(.body)

                            Text(Strings.biometricAuth)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .tint(.pink)
            } else {
                HStack(spacing: 12) {
                    Image(systemName: "faceid")
                        .font(.system(size: 20))
                        .foregroundStyle(.secondary)
                        .frame(width: 24)

                    Text(Strings.biometricNotAvailable)
                        .font(.subheadline)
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

    private var notificationsSection: some View {
        Section {
            if hasDeviceToken {
                Button {
                    Task {
                        await testPushNotification()
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "bell.badge.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.orange)
                            .frame(width: 24)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(Strings.testPush)
                                .font(.body)
                                .foregroundStyle(.primary)

                            if isSendingPush {
                                Text(Strings.sending)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            } else if let result = pushTestResult {
                                switch result {
                                case .success:
                                    Text(Strings.pushSent)
                                        .font(.caption)
                                        .foregroundStyle(.green)
                                case .failure(let message):
                                    Text(message)
                                        .font(.caption)
                                        .foregroundStyle(.red)
                                }
                            }
                        }

                        Spacer()

                        if isSendingPush {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                    }
                }
                .disabled(isSendingPush)
            } else {
                HStack(spacing: 12) {
                    Image(systemName: "bell.slash.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.secondary)
                        .frame(width: 24)

                    Text(Strings.pushNotAvailable)
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text(Strings.notificationsSection)
        } footer: {
            Text(hasDeviceToken ? Strings.testPushDescription : Strings.pushNotAvailableDescription)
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
            .disabled(serverURL == DefaultValues.serverURL)
        } footer: {
            Text(Strings.resetDescription)
        }
    }

    private var savedConfirmationView: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
            Text(Strings.saved)
                .font(.subheadline)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        )
        .padding(.bottom, 20)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .onAppear {
            // Haptic feedback
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)

            // Auto-hide after delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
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

        // Basic URL validation
        if let url = URL(string: urlString),
           let scheme = url.scheme,
           (scheme == "http" || scheme == "https"),
           url.host != nil {
            isValidURL = true
        } else {
            isValidURL = false
        }
    }

    private func saveIfValid() {
        if canSave {
            saveSettings()
        }
    }

    private func saveSettings() {
        isURLFieldFocused = false
        serverURL = editedURL

        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            showSaveConfirmation = true
        }
    }

    private func resetToDefault() {
        editedURL = DefaultValues.serverURL
        serverURL = DefaultValues.serverURL
        isValidURL = true

        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            showSaveConfirmation = true
        }
    }

    @MainActor
    private func testPushNotification() async {
        guard let token = CarbureNetworkService.shared.currentToken else {
            pushTestResult = .failure(Strings.pushFailed)
            return
        }

        guard let url = URL(string: serverURL + "device/push") else {
            pushTestResult = .failure(Strings.pushFailed)
            return
        }

        isSendingPush = true
        pushTestResult = nil

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (_, response) = try await URLSession.shared.data(for: request)

            if let httpResponse = response as? HTTPURLResponse,
               (200...299).contains(httpResponse.statusCode) {
                pushTestResult = .success

                // Haptic feedback
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.success)
            } else {
                pushTestResult = .failure(Strings.pushFailed)
            }
        } catch {
            pushTestResult = .failure(Strings.pushFailed)
        }

        isSendingPush = false
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        SettingView()
            .environmentObject(LoginViewModel())
    }
}
