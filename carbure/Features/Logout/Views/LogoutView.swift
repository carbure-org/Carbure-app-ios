//
//  LogoutView.swift
//  carbure
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import SwiftUI

struct LogoutView: View {

    // MARK: - Properties

    @EnvironmentObject private var loginViewModel: LoginViewModel
    @Environment(\.dismiss) private var dismiss

    // MARK: - Constants

    private enum Layout {
        static let iconSize: CGFloat = 60
        static let contentSpacing: CGFloat = 16
        static let iconTopPadding: CGFloat = 20
        static let verticalPadding: CGFloat = 20
    }

    private enum Strings {
        static let title = NSLocalizedString("Logout", comment: "Logout screen title")
        static let message = NSLocalizedString("Are you sure you want to logout?", comment: "Logout confirmation message")
        static let description = NSLocalizedString("You will need to log in again to access your data.", comment: "Logout description")
        static let confirm = NSLocalizedString("Log out", comment: "Confirm logout button")
        static let cancel = NSLocalizedString("Cancel", comment: "Cancel button")
        static let cancelHint = NSLocalizedString("Goes back without logging out", comment: "Logout cancel button accessibility hint")
    }

    // MARK: - Body

    var body: some View {
        List {
            infoSection
            confirmSection
            cancelSection
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Strings.title)
        .navigationBarTitleDisplayMode(.large)
    }

    // MARK: - View Components

    private var infoSection: some View {
        Section {
            HStack {
                Spacer()
                VStack(spacing: Layout.contentSpacing) {
                    // Warning icon
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                        .font(.system(size: Layout.iconSize))
                        .foregroundStyle(.red)
                        .padding(.top, Layout.iconTopPadding)

                    Text(Strings.message)
                        .font(Typography.headline)
                        .multilineTextAlignment(.center)

                    Text(Strings.description)
                        .font(Typography.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, Layout.verticalPadding)
                Spacer()
            }
        }
    }

    private var confirmSection: some View {
        Section {
            Button(role: .destructive) {
                logout()
            } label: {
                HStack {
                    Spacer()
                    Text(Strings.confirm)
                        .fontWeight(.semibold)
                    Spacer()
                }
            }
            .accessibilityLabel(Strings.confirm)
            .accessibilityHint(Strings.description)
        }
    }

    private var cancelSection: some View {
        Section {
            Button {
                dismiss()
            } label: {
                HStack {
                    Spacer()
                    Text(Strings.cancel)
                    Spacer()
                }
            }
            .accessibilityLabel(Strings.cancel)
            .accessibilityHint(Strings.cancelHint)
        }
    }

    // MARK: - Actions

    private func logout() {
        loginViewModel.logout()
        dismiss()
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        LogoutView()
            .environmentObject(LoginViewModel())
    }
}
