//
//  ServerLinkHandler.swift
//  carbure
//
//  Created by Ludovic Toinel on October 2026.
//

import SwiftUI

/// Opens the server links (`https://carbure.org/app/?server=…`) the app is launched with,
/// and asks the user to confirm the server before using it.
struct ServerLinkHandler: ViewModifier {

    @EnvironmentObject private var viewModel: LoginViewModel

    private enum Strings {
        static let title = NSLocalizedString("Connect to this server?", comment: "Server link confirmation title")
        static let use = NSLocalizedString("Use this server", comment: "Server link confirmation button")
        static let cancel = NSLocalizedString("Cancel", comment: "Cancel button")
        static let useHint = NSLocalizedString("Fills the login form with this server", comment: "Server link confirmation accessibility hint")
        static let message = NSLocalizedString(
            "The link opens Carbure on %@. Only continue if it is your server: your password will be sent to it.",
            comment: "Server link confirmation message; the argument is the server URL"
        )
        static let signOutNotice = NSLocalizedString(
            "You will be signed out of the current server.",
            comment: "Server link confirmation, when a session is open"
        )
    }

    private var isPresented: Binding<Bool> {
        Binding(
            get: { viewModel.pendingServerLink != nil },
            set: { if !$0 { viewModel.dismissServerLink() } }
        )
    }

    func body(content: Content) -> some View {
        content
            .onOpenURL { viewModel.open($0) }
            .alert(Strings.title, isPresented: isPresented, presenting: viewModel.pendingServerLink) { _ in
                Button(Strings.use) { viewModel.applyServerLink() }
                    .accessibilityHint(Strings.useHint)
                Button(Strings.cancel, role: .cancel) { viewModel.dismissServerLink() }
            } message: { link in
                Text(message(for: link))
            }
    }

    private func message(for link: ServerLink) -> String {
        let text = String(format: Strings.message, link.serverURL)
        return viewModel.isAuthenticated ? text + "\n\n" + Strings.signOutNotice : text
    }
}

extension View {
    /// Handle the server links the app is opened with.
    func handlesServerLinks() -> some View {
        modifier(ServerLinkHandler())
    }
}
