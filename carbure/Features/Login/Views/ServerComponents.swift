//
//  ServerComponents.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import SwiftUI

// MARK: - URL Field

/// The address of a server, with a warning when it is not secured.
struct ServerURLField: View {

    @Binding var url: String
    let onSubmit: () -> Void

    private enum Layout {
        static let spacing: CGFloat = 16
        static let padding: CGFloat = 16
        static let labelSpacing: CGFloat = 6
        static let cornerRadius: CGFloat = 12
    }

    private enum Strings {
        static let serverURL = NSLocalizedString("Server URL", comment: "Server URL field label")
        static let placeholder = NSLocalizedString("https://api.example.com/", comment: "Server URL placeholder")
        static let hint = NSLocalizedString("Enter the URL of your Carbure API server", comment: "Server URL field accessibility hint")
    }

    var body: some View {
        VStack(spacing: Layout.spacing) {
            VStack(alignment: .leading, spacing: Layout.labelSpacing) {
                LoginFieldLabel(text: Strings.serverURL, icon: "server.rack")

                TextField(Strings.placeholder, text: $url)
                    .textFieldStyle(.plain)
                    .autocapitalization(.none)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .textContentType(.URL)
                    .submitLabel(.done)
                    .onSubmit(onSubmit)
                    .accessibilityLabel(Strings.serverURL)
                    .accessibilityHint(Strings.hint)
            }
            .padding(Layout.padding)
            .background(
                RoundedRectangle(cornerRadius: Layout.cornerRadius)
                    .fill(Color(.systemBackground))
            )

            InsecureServerWarning(url: url)
        }
    }
}

// MARK: - Test Result

/// Says whether the tested server can be used, or precisely why not; nothing before the end
/// of a test.
struct ServerCheckStatus: View {

    let check: ServerCheck

    private enum Strings {
        static let reachable = NSLocalizedString("Server reachable (version %@)", comment: "Server test succeeded, with the server version")
        static let notCarbure = NSLocalizedString("No Carbure server at this address. It usually ends with /api/", comment: "Server test: something else than Carbure answers")
        static let invalidCertificate = NSLocalizedString("The security certificate of the server is not valid", comment: "Server test: HTTPS certificate refused")
        static let serverError = NSLocalizedString("Server error. Please try again later", comment: "Server error")
        static let unreachable = NSLocalizedString("Unable to reach the server. Please check the URL", comment: "Server test failed")
    }

    var body: some View {
        switch check {
        case .idle, .checking:
            EmptyView()
        case .reachable(let version):
            ServerStatusLabel(text: String(format: Strings.reachable, version), icon: "checkmark.circle.fill", color: .green)
        case .updateRequired:
            warning(LoginError.updateRequired)
        case .serverTooOld:
            warning(LoginError.serverTooOld)
        case .notCarbure:
            failure(Strings.notCarbure)
        case .invalidCertificate:
            failure(Strings.invalidCertificate)
        case .serverError:
            failure(Strings.serverError)
        case .unreachable:
            failure(Strings.unreachable)
        }
    }

    private func warning(_ error: LoginError) -> some View {
        ServerStatusLabel(text: error.errorDescription ?? "", icon: "exclamationmark.triangle.fill", color: .orange)
    }

    private func failure(_ text: String) -> some View {
        ServerStatusLabel(text: text, icon: "xmark.circle.fill", color: .red)
    }
}

/// Warns that the connection to `url` is in clear text, when it is.
struct InsecureServerWarning: View {

    let url: String

    private enum Strings {
        static let insecure = NSLocalizedString(
            "Connection not secured: passwords and banking data travel in clear text. Use HTTPS if the server can be reached from outside your local network.",
            comment: "Warning under an http:// server address"
        )
    }

    var body: some View {
        if ServerConfiguration.isInsecure(url) {
            ServerStatusLabel(text: Strings.insecure, icon: "exclamationmark.triangle.fill", color: .orange)
        }
    }
}

private struct ServerStatusLabel: View {

    let text: String
    let icon: String
    let color: Color

    private enum Layout {
        static let spacing: CGFloat = 6
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Layout.spacing) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(text)
                .foregroundStyle(.primary)
            Spacer(minLength: 0)
        }
        .font(Typography.caption)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Installation Help

/// Tells the many users without a server that the app needs one, and how to install it.
struct InstallationHelp: View {

    private enum Layout {
        static let spacing: CGFloat = 4
    }

    private enum Strings {
        static let serverRequired = NSLocalizedString("Carbure needs your own server, installed by you or someone close to you.", comment: "Login footer explaining that the app needs a Carbure server")
        static let installServer = NSLocalizedString("How to install a server", comment: "Link to the installation page of carbure.org")
        static let installServerHint = NSLocalizedString("Opens the installation guide on carbure.org", comment: "Install server link accessibility hint")
    }

    var body: some View {
        VStack(spacing: Layout.spacing) {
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
}
