//
//  MfaSettingsView.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import SwiftUI

/// Two-factor authentication of the account: set up an authenticator app, new recovery
/// codes, disabling.
struct MfaSettingsView: View {

    // MARK: - Properties

    @StateObject private var viewModel = MfaViewModel()

    // MARK: - Constants

    enum Strings {
        static let title = NSLocalizedString("Two-factor authentication", comment: "Two-factor authentication section of My profile")
        static let on = NSLocalizedString("On (two-factor authentication)", value: "On", comment: "Two-factor authentication on")
        static let off = NSLocalizedString("Off (two-factor authentication)", value: "Off", comment: "Two-factor authentication off")
        static let recoveryLeft = NSLocalizedString("%d recovery codes left.", comment: "Recovery codes left, plural")
        static let requiredHelp = NSLocalizedString(
            "The administrator requires a code of an authenticator app (Google Authenticator, Microsoft Authenticator, 2FAS…) at login, except from a known mobile device or a trusted browser.",
            comment: "Two-factor authentication required help"
        )
        static let optionalHelp = NSLocalizedString(
            "Protect your account with the code of an authenticator app (Google Authenticator, Microsoft Authenticator, 2FAS…), asked at each login, except from a known mobile device or a trusted browser.",
            comment: "Two-factor authentication optional help"
        )
        static let setup = NSLocalizedString("Set up an app", comment: "Set up an authenticator app")
        static let renewCodes = NSLocalizedString("New recovery codes", comment: "Renew the recovery codes")
        static let disable = NSLocalizedString("Disable", comment: "Disable two-factor authentication")
    }

    // MARK: - Body

    var body: some View {
        List {
            statusSection
            actionsSection
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Strings.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .sheet(isPresented: isAskingCode) { MfaCodeSheet(viewModel: viewModel) }
        .sheet(isPresented: hasRecoveryCodes) {
            RecoveryCodesView(codes: viewModel.recoveryCodes, onDone: viewModel.codesKept)
        }
    }

    // MARK: - View Components

    private var statusSection: some View {
        Section {
            if let status = viewModel.status {
                LabeledContent(Strings.title, value: status.enabled ? Strings.on : Strings.off)
                if status.enabled {
                    Text(String.localizedStringWithFormat(Strings.recoveryLeft, status.recoveryCodesLeft))
                        .foregroundStyle(.secondary)
                }
            } else if viewModel.isLoading {
                ProgressView()
            } else if let error = viewModel.loadError {
                Text(error).foregroundStyle(.red)
            }
        } footer: {
            if let status = viewModel.status {
                Text(status.required ? Strings.requiredHelp : Strings.optionalHelp)
            }
        }
    }

    @ViewBuilder
    private var actionsSection: some View {
        if let status = viewModel.status {
            Section {
                if status.enabled {
                    Button(Strings.renewCodes) { viewModel.ask(.renewCodes) }
                    Button(Strings.disable, role: .destructive) { viewModel.ask(.disable) }
                } else {
                    Button(Strings.setup) { Task { await viewModel.startSetup() } }
                        .disabled(viewModel.isBusy)
                }
            } footer: {
                if viewModel.setup == nil, viewModel.action == nil {
                    ProfileResultText(message: viewModel.message ?? viewModel.error, failed: viewModel.message == nil)
                }
            }
        }
    }

    private var isAskingCode: Binding<Bool> {
        Binding(get: { viewModel.isAskingCode }, set: { if !$0 { viewModel.cancel() } })
    }

    private var hasRecoveryCodes: Binding<Bool> {
        Binding(get: { !viewModel.recoveryCodes.isEmpty && !viewModel.isAskingCode }, set: { if !$0 { viewModel.codesKept() } })
    }
}

/// The code of the authenticator app: to finish its setup, or to confirm an action.
private struct MfaCodeSheet: View {

    @ObservedObject var viewModel: MfaViewModel
    @Environment(\.openURL) private var openURL

    private enum Strings {
        static let setupTitle = NSLocalizedString("Set up two-factor authentication", comment: "Set up two-factor authentication title")
        static let disableTitle = NSLocalizedString("Disable two-factor authentication", comment: "Disable two-factor authentication title")
        static let renewTitle = NSLocalizedString("New recovery codes", comment: "Renew the recovery codes")
        static let enrollHelp = NSLocalizedString(
            "Add this key to your authenticator app, then type the 6-digit code it shows.",
            comment: "Two-factor setup from the profile"
        )
        static let codeHelp = NSLocalizedString(
            "New recovery codes need a code of the app; disabling also accepts a recovery code.",
            comment: "Two-factor code help in the profile"
        )
        static let disableWarning = NSLocalizedString(
            "The app and the recovery codes will no longer work and your trusted browsers are revoked. If the administrator requires it, a new app will be asked at your next login.",
            comment: "Disable two-factor authentication warning"
        )
        static let code = NSLocalizedString("Verification code", comment: "Two-factor code field")
        static let codeOrRecovery = NSLocalizedString("Code of the app or recovery code", comment: "Two-factor code or recovery code field")
        static let openApp = NSLocalizedString("Add to an authenticator app", comment: "Open the otpauth link")
        static let copyKey = NSLocalizedString("Copy the key", comment: "Copy the two-factor secret")
        static let copyKeyHint = NSLocalizedString("Copies the key to the clipboard", comment: "Copy the two-factor secret accessibility hint")
        static let enable = NSLocalizedString("Enable", comment: "Enable two-factor authentication")
        static let disable = NSLocalizedString("Disable", comment: "Disable two-factor authentication")
        static let verify = NSLocalizedString("Verify", comment: "Send the two-factor code")
        static let cancel = NSLocalizedString("Cancel", comment: "Cancel button")
    }

    private var disabling: Bool { viewModel.action == .disable }

    var body: some View {
        NavigationStack {
            Form {
                explanation
                Section {
                    TextField(disabling ? Strings.codeOrRecovery : Strings.code, text: $viewModel.code)
                        .textContentType(.oneTimeCode)
                        .keyboardType(.asciiCapable)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onSubmit { Task { await viewModel.submit() } }
                } footer: {
                    ProfileResultText(message: viewModel.error, failed: true)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .disabled(viewModel.isBusy)
        }
        .interactiveDismissDisabled()
    }

    @ViewBuilder
    private var explanation: some View {
        if let setup = viewModel.setup {
            Section {
                Text(setup.secret)
                    .font(Typography.body.monospaced())
                    .textSelection(.enabled)
                if let url = setup.otpauthURL {
                    Button(Strings.openApp) { openURL(url) }
                }
                Button(Strings.copyKey) { UIPasteboard.general.string = setup.secret }
                    .accessibilityHint(Strings.copyKeyHint)
            } header: {
                Text(Strings.enrollHelp).textCase(nil)
            }
        } else {
            Section {
                Text(disabling ? Strings.disableWarning : Strings.codeHelp)
            }
        }
    }

    private var title: String {
        if viewModel.setup != nil { return Strings.setupTitle }
        return disabling ? Strings.disableTitle : Strings.renewTitle
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(Strings.cancel) { viewModel.cancel() }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button(viewModel.setup != nil ? Strings.enable : disabling ? Strings.disable : Strings.verify) {
                Task { await viewModel.submit() }
            }
            .tint(disabling ? .red : nil)
            .disabled(!viewModel.canSubmit)
        }
    }
}
