//
//  MfaView.swift
//  carbure
//
//  Created by Ludovic Toinel on 17/10/2026.
//

import SwiftUI

/// Second step of a two-factor login: the code of the authenticator app. A user who has
/// no authenticator yet first registers the secret given by the server.
struct MfaView: View {

    // MARK: - Properties

    @EnvironmentObject private var viewModel: LoginViewModel
    @Environment(\.openURL) private var openURL
    @FocusState private var isCodeFocused: Bool

    let challenge: MfaChallenge

    // MARK: - Constants

    private enum Layout {
        static let spacing: CGFloat = 20
        static let sectionSpacing: CGFloat = 8
        static let padding: CGFloat = 24
        static let cornerRadius: CGFloat = 12
        static let fieldPadding: CGFloat = 14
        static let buttonHeight: CGFloat = 50
        static let iconSize: CGFloat = 44
        static let codeKerning: CGFloat = 4
    }

    private enum Strings {
        static let title = NSLocalizedString("Two-factor authentication", comment: "Two-factor login title")
        static let verifyMessage = NSLocalizedString("Enter the code shown by your authenticator app.", comment: "Two-factor login message")
        static let enrollMessage = NSLocalizedString("Your server requires two-factor authentication. Add this key to your authenticator app, then enter the code it shows.", comment: "Two-factor registration message")
        static let openApp = NSLocalizedString("Add to an authenticator app", comment: "Open the otpauth link")
        static let openAppHint = NSLocalizedString("Opens your authenticator app with the key", comment: "Open the otpauth link accessibility hint")
        static let copyKey = NSLocalizedString("Copy the key", comment: "Copy the two-factor secret")
        static let codePlaceholder = NSLocalizedString("Code or recovery code", comment: "Two-factor code placeholder")
        static let verify = NSLocalizedString("Verify", comment: "Send the two-factor code")
        static let verifyHint = NSLocalizedString("Sends the code to the server", comment: "Verify accessibility hint")
        static let copyKeyHint = NSLocalizedString("Copies the key to the clipboard", comment: "Copy the two-factor secret accessibility hint")
        static let cancel = NSLocalizedString("Cancel", comment: "Cancel button")
        static let cancelHint = NSLocalizedString("Cancels the sign-in", comment: "Two-factor login cancel button accessibility hint")
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(Strings.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { cancelButton }
                .onAppear { isCodeFocused = challenge.kind == .verify }
        }
    }

    // MARK: - View Components

    private var content: some View {
        ScrollView {
            VStack(spacing: Layout.spacing) {
                header
                if challenge.kind == .enroll { enrollSection }
                codeField
                errorLabel
                verifyButton
            }
            .padding(Layout.padding)
        }
    }

    private var header: some View {
        VStack(spacing: Layout.sectionSpacing) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: Layout.iconSize))
                .foregroundStyle(Color.pink)
                .accessibilityHidden(true)
            Text(challenge.kind == .enroll ? Strings.enrollMessage : Strings.verifyMessage)
                .font(Typography.body)
                .multilineTextAlignment(.center)
        }
    }

    @ViewBuilder
    private var enrollSection: some View {
        if let secret = challenge.secret {
            VStack(spacing: Layout.sectionSpacing) {
                Text(secret)
                    .font(Typography.body.monospaced())
                    .textSelection(.enabled)
                    .multilineTextAlignment(.center)
                    .padding(Layout.fieldPadding)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: Layout.cornerRadius).fill(Color(.secondarySystemBackground)))

                if let url = challenge.otpauthURL {
                    Button(Strings.openApp) { openURL(url) }
                        .accessibilityLabel(Strings.openApp)
                        .accessibilityHint(Strings.openAppHint)
                }
                Button(Strings.copyKey) { UIPasteboard.general.string = secret }
                    .accessibilityLabel(Strings.copyKey)
                    .accessibilityHint(Strings.copyKeyHint)
            }
        }
    }

    private var codeField: some View {
        TextField(Strings.codePlaceholder, text: $viewModel.mfaCode)
            .font(Typography.title)
            .kerning(Layout.codeKerning)
            .multilineTextAlignment(.center)
            .textContentType(.oneTimeCode)
            .keyboardType(.asciiCapable)
            .autocapitalization(.none)
            .autocorrectionDisabled()
            .focused($isCodeFocused)
            .submitLabel(.go)
            .onSubmit(verify)
            .padding(Layout.fieldPadding)
            .background(RoundedRectangle(cornerRadius: Layout.cornerRadius).fill(Color(.secondarySystemBackground)))
            .accessibilityLabel(Strings.codePlaceholder)
            .accessibilityHint(Strings.verifyMessage)
    }

    @ViewBuilder
    private var errorLabel: some View {
        if let message = viewModel.errorMessage {
            Text(message)
                .font(Typography.caption)
                .foregroundStyle(.red)
                .multilineTextAlignment(.center)
        }
    }

    private var verifyButton: some View {
        Button(action: verify) {
            Group {
                if viewModel.isLoading {
                    ProgressView().tint(.white)
                } else {
                    Text(Strings.verify)
                }
            }
            .font(Typography.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: Layout.buttonHeight)
            .background(
                RoundedRectangle(cornerRadius: Layout.cornerRadius)
                    .fill(viewModel.isMfaCodeValid ? Color.pink : Color.gray)
            )
        }
        .disabled(!viewModel.isMfaCodeValid || viewModel.isLoading)
        .accessibilityLabel(Strings.verify)
        .accessibilityHint(Strings.verifyHint)
    }

    private var cancelButton: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(Strings.cancel) { viewModel.cancelMfa() }
                .accessibilityLabel(Strings.cancel)
                .accessibilityHint(Strings.cancelHint)
        }
    }

    // MARK: - Actions

    private func verify() {
        guard viewModel.isMfaCodeValid else { return }
        Task { await viewModel.submitMfaCode() }
    }
}

// MARK: - Recovery Codes

/// Recovery codes given once when the authenticator was registered at login.
struct RecoveryCodesView: View {

    // MARK: - Properties

    @EnvironmentObject private var viewModel: LoginViewModel

    // MARK: - Constants

    private enum Layout {
        static let spacing: CGFloat = 16
        static let codeSpacing: CGFloat = 6
        static let padding: CGFloat = 24
        static let cornerRadius: CGFloat = 12
        static let buttonHeight: CGFloat = 50
    }

    private enum Strings {
        static let title = NSLocalizedString("Recovery codes", comment: "Recovery codes title")
        static let message = NSLocalizedString("Keep these codes in a safe place. Each one lets you sign in once if you lose your phone. They will not be shown again.", comment: "Recovery codes message")
        static let copy = NSLocalizedString("Copy the codes", comment: "Copy the recovery codes")
        static let copyHint = NSLocalizedString("Copies the codes to the clipboard", comment: "Copy the recovery codes accessibility hint")
        static let done = NSLocalizedString("I have kept them", comment: "Recovery codes kept button")
        static let doneHint = NSLocalizedString("Opens the app", comment: "Recovery codes kept accessibility hint")
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(Strings.title)
                .navigationBarTitleDisplayMode(.inline)
        }
        .interactiveDismissDisabled()
    }

    // MARK: - View Components

    private var content: some View {
        ScrollView {
            VStack(spacing: Layout.spacing) {
                Text(Strings.message)
                    .font(Typography.body)
                    .multilineTextAlignment(.center)
                codesList
                copyButton
                doneButton
            }
            .padding(Layout.padding)
        }
    }

    private var copyButton: some View {
        Button(Strings.copy) { UIPasteboard.general.string = viewModel.recoveryCodes.joined(separator: "\n") }
            .accessibilityLabel(Strings.copy)
            .accessibilityHint(Strings.copyHint)
    }

    private var codesList: some View {
        VStack(spacing: Layout.codeSpacing) {
            ForEach(viewModel.recoveryCodes, id: \.self) { code in
                Text(code)
                    .font(Typography.body.monospaced())
                    .textSelection(.enabled)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(RoundedRectangle(cornerRadius: Layout.cornerRadius).fill(Color(.secondarySystemBackground)))
    }

    private var doneButton: some View {
        Button(action: viewModel.acknowledgeRecoveryCodes) {
            Text(Strings.done)
                .font(Typography.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: Layout.buttonHeight)
                .background(RoundedRectangle(cornerRadius: Layout.cornerRadius).fill(Color.pink))
        }
        .accessibilityLabel(Strings.done)
        .accessibilityHint(Strings.doneHint)
    }
}
