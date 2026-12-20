//
//  AccountView.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import SwiftUI

/// The profile section of My profile: names, email, language, password and theme.
struct AccountView: View {

    // MARK: - Properties

    @StateObject private var viewModel = AccountViewModel()

    // MARK: - Constants

    private enum Strings {
        static let title = NSLocalizedString("Profile", comment: "Profile section of My profile")
        static let username = NSLocalizedString("Username", comment: "Username field")
        static let firstname = NSLocalizedString("First name", comment: "First name field")
        static let lastname = NSLocalizedString("Last name", comment: "Last name field")
        static let email = NSLocalizedString("Email", comment: "Email field")
        static let language = NSLocalizedString("Language", comment: "Language field")
        static let languageHelp = NSLocalizedString(
            "Language of the portal, of the notifications and of the emails.",
            comment: "Language field help"
        )
        static let password = NSLocalizedString("Password", comment: "Password section")
        static let passwordKeep = NSLocalizedString("Leave blank to keep unchanged", comment: "New password placeholder")
        static let currentPassword = NSLocalizedString("Current password", comment: "Current password field")
        static let currentPasswordHelp = NSLocalizedString(
            "Required to change your password or your email",
            comment: "Current password help"
        )
        static let tooShort = NSLocalizedString("The password must contain at least %d characters", comment: "API error password_too_short")
        static let save = NSLocalizedString("Save", comment: "Save button")
        static let unavailable = NSLocalizedString("Your profile could not be loaded.", comment: "Profile not loaded")
        static let retry = NSLocalizedString("Retry", comment: "Retry button")
    }

    // MARK: - Body

    var body: some View {
        content
            .navigationTitle(Strings.title)
            .navigationBarTitleDisplayMode(.inline)
            .task { await viewModel.load() }
    }

    // MARK: - View Components

    @ViewBuilder
    private var content: some View {
        if viewModel.profile == nil, viewModel.isLoading {
            ProgressView()
        } else if viewModel.profile == nil {
            ContentUnavailableView {
                Label(Strings.unavailable, systemImage: "person.crop.circle.badge.exclamationmark")
            } description: {
                Text(viewModel.loadError ?? "")
            } actions: {
                Button(Strings.retry) { Task { await viewModel.load() } }
            }
        } else {
            form
        }
    }

    private var form: some View {
        Form {
            identitySection
            languageSection
            passwordSection
            saveSection
            AppearanceSection()
        }
        .disabled(viewModel.isSaving)
    }

    private var identitySection: some View {
        Section {
            LabeledContent(Strings.username, value: viewModel.profile?.username ?? "")
            TextField(Strings.firstname, text: $viewModel.draft.firstname)
                .textContentType(.givenName)
            TextField(Strings.lastname, text: $viewModel.draft.lastname)
                .textContentType(.familyName)
            TextField(Strings.email, text: $viewModel.draft.email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
    }

    private var languageSection: some View {
        Section {
            Picker(Strings.language, selection: $viewModel.draft.language) {
                ForEach(AccountDraft.languages, id: \.self) { language in
                    Text(AccountDraft.languageName(language)).tag(language)
                }
            }
        } footer: {
            Text(Strings.languageHelp)
        }
    }

    private var passwordSection: some View {
        Section {
            SecureField(Strings.passwordKeep, text: $viewModel.draft.password)
                .textContentType(.newPassword)
                .accessibilityLabel(Strings.password)
            if viewModel.needsCurrentPassword {
                SecureField(Strings.currentPassword, text: $viewModel.draft.currentPassword)
                    .textContentType(.password)
            }
        } header: {
            Text(Strings.password)
        } footer: {
            VStack(alignment: .leading) {
                if viewModel.isPasswordTooShort {
                    Text(String(format: Strings.tooShort, AccountDraft.minimumPassword)).foregroundStyle(.red)
                }
                if viewModel.needsCurrentPassword { Text(Strings.currentPasswordHelp) }
            }
        }
    }

    private var saveSection: some View {
        Section {
            Button {
                Task { await viewModel.save() }
            } label: {
                HStack {
                    Text(Strings.save)
                    Spacer()
                    if viewModel.isSaving { ProgressView() }
                }
            }
            .disabled(!viewModel.canSave)
        } footer: {
            ProfileResultText(message: viewModel.message, failed: !viewModel.saved)
        }
    }
}
