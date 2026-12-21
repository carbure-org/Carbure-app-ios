//
//  MfaViewModel.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import Foundation

/// What a code of the authenticator app confirms, once two-factor authentication is on.
enum MfaAction: Equatable {
    case renewCodes
    case disable
}

/// Two-factor authentication of the account: set up, recovery codes and disabling.
@MainActor
final class MfaViewModel: ObservableObject {

    @Published private(set) var status: MfaStatus?
    @Published private(set) var isLoading = true
    @Published private(set) var loadError: String?
    /// The authenticator app being set up, until its first code.
    @Published private(set) var setup: MfaSetup?
    @Published private(set) var action: MfaAction?
    @Published var code = "" {
        didSet { if code != oldValue { error = nil } }
    }
    @Published private(set) var isBusy = false
    @Published private(set) var error: String?
    /// New recovery codes, shown once.
    @Published private(set) var recoveryCodes: [String] = []
    @Published private(set) var message: String?

    private let networkService: CarbureNetworkService

    private enum Strings {
        static let enabled = NSLocalizedString("Two-factor authentication enabled", comment: "Two-factor authentication enabled")
        static let disabled = NSLocalizedString("Two-factor authentication disabled", comment: "Two-factor authentication disabled")
    }

    init(networkService: CarbureNetworkService = .shared) {
        self.networkService = networkService
    }

    var canSubmit: Bool { !code.trimmingCharacters(in: .whitespaces).isEmpty && !isBusy }

    /// Whether a code is asked: to finish the setup, or to confirm an action.
    var isAskingCode: Bool { setup != nil || action != nil }

    func load() async {
        isLoading = status == nil
        loadError = nil
        do {
            status = try await networkService.fetchMfaStatus()
        } catch {
            loadError = error.localizedDescription
        }
        isLoading = false
    }

    /// Ask the server for a new secret, to add to the authenticator app.
    func startSetup() async {
        await busy {
            let setup = try await networkService.setupMfa()
            self.setup = setup
            code = ""
        }
    }

    /// Ask the code of the app for `action`.
    func ask(_ action: MfaAction) {
        self.action = action
        code = ""
        error = nil
        message = nil
    }

    /// Leave the setup or the action asked.
    func cancel() {
        setup = nil
        action = nil
        code = ""
        error = nil
    }

    /// Send the code: enable the app being set up, or confirm the action asked.
    func submit() async {
        guard canSubmit else { return }
        let code = self.code.filter { !$0.isWhitespace }
        if setup != nil {
            await busy { try await done(Strings.enabled, codes: networkService.enableMfa(code: code)) }
        } else if action == .renewCodes {
            await busy { try await done(nil, codes: networkService.renewRecoveryCodes(code: code)) }
        } else if action == .disable {
            await busy {
                try await networkService.disableMfa(code: code)
                await done(Strings.disabled, codes: [])
            }
        }
    }

    /// The recovery codes were kept: they are no longer shown.
    func codesKept() {
        recoveryCodes = []
    }

    private func done(_ message: String?, codes: [String]) async {
        if let fresh = try? await networkService.fetchMfaStatus() { status = fresh }
        setup = nil
        action = nil
        code = ""
        recoveryCodes = codes
        self.message = message
    }

    private func busy(_ body: () async throws -> Void) async {
        isBusy = true
        error = nil
        message = nil
        do {
            try await body()
        } catch {
            self.error = ProfileErrors.message(error)
        }
        isBusy = false
    }
}
