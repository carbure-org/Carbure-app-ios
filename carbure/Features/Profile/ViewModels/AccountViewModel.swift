//
//  AccountViewModel.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import Foundation

/// The fields of the profile being edited; empty passwords change nothing.
struct AccountDraft: Equatable {
    var email = ""
    var firstname = ""
    var lastname = ""
    var language = ""
    var password = ""
    var currentPassword = ""

    /// Shortest password the server accepts.
    static let minimumPassword = 8
    /// Languages of the portal, of the notifications and of the emails.
    static let languages = ["fr", "en", "de", "es", "it", "pt"]

    init() {}

    init(profile: UserProfile) {
        email = profile.email ?? ""
        firstname = profile.firstname ?? ""
        lastname = profile.lastname ?? ""
        language = profile.language ?? ""
    }

    /// Name of `language` in its own language, e.g. "Français".
    static func languageName(_ language: String) -> String {
        Locale(identifier: language).localizedString(forLanguageCode: language)?.capitalized(with: Locale(identifier: language))
            ?? language
    }
}

/// The profile section of My profile: names, email, language and password.
@MainActor
final class AccountViewModel: ObservableObject {

    @Published private(set) var profile: UserProfile?
    /// The fields typed; a change clears the result of the last save.
    @Published var draft = AccountDraft() {
        didSet { if draft != oldValue { message = nil; saved = false } }
    }
    @Published private(set) var isLoading = false
    @Published private(set) var isSaving = false
    @Published private(set) var loadError: String?
    /// Result of the last save: saved, or why not.
    @Published private(set) var message: String?
    @Published private(set) var saved = false

    private let store: ProfileStore

    private enum Strings {
        static let saved = NSLocalizedString("Profile updated", comment: "Profile saved")
    }

    init(store: ProfileStore = .shared) {
        self.store = store
        profile = store.profile
        draft = store.profile.map(AccountDraft.init(profile:)) ?? AccountDraft()
    }

    private var emailChanged: Bool { profile != nil && draft.email != (profile?.email ?? "") }

    /// The server asks the current password to change the password or the email.
    var needsCurrentPassword: Bool { !draft.password.isEmpty || emailChanged }

    var isPasswordTooShort: Bool { !draft.password.isEmpty && draft.password.count < AccountDraft.minimumPassword }

    var canSave: Bool {
        update.changesSomething && !isSaving && !isPasswordTooShort && (!needsCurrentPassword || !draft.currentPassword.isEmpty)
    }

    /// Only the changed fields, as the server keeps the others.
    var update: ProfileUpdate {
        guard let profile else { return ProfileUpdate() }
        func changed(_ value: String, _ saved: String?) -> String? {
            let trimmed = value.trimmingCharacters(in: .whitespaces)
            return trimmed == (saved ?? "") ? nil : trimmed
        }
        return ProfileUpdate(
            email: changed(draft.email, profile.email),
            firstname: changed(draft.firstname, profile.firstname),
            lastname: changed(draft.lastname, profile.lastname),
            language: draft.language.isEmpty || draft.language == profile.language ? nil : draft.language,
            password: draft.password.isEmpty ? nil : draft.password,
            currentPassword: needsCurrentPassword && !draft.currentPassword.isEmpty ? draft.currentPassword : nil
        )
    }

    /// Read the profile again; the fields being typed are kept.
    func load() async {
        isLoading = profile == nil
        loadError = nil
        do {
            let fresh = try await store.refresh()
            let untouched = profile.map { draft == AccountDraft(profile: $0) } ?? true
            profile = fresh
            if untouched { draft = AccountDraft(profile: fresh) }
        } catch {
            if profile == nil { loadError = error.localizedDescription }
        }
        isLoading = false
    }

    /// Save the changed fields; the passwords are cleared once saved.
    func save() async {
        guard canSave else { return }
        isSaving = true
        message = nil
        do {
            let fresh = try await store.save(update)
            profile = fresh
            draft = AccountDraft(profile: fresh)
            saved = true
            message = Strings.saved
        } catch {
            message = ProfileErrors.message(error)
        }
        isSaving = false
    }
}
