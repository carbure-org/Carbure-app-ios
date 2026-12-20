//
//  ProfileView.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import SwiftUI

/// My profile: the user, then the sections of the account the server has, as the tabs of
/// the portal.
struct ProfileView: View {

    // MARK: - Properties

    @StateObject private var viewModel = ProfileViewModel()
    @ObservedObject private var store = ProfileStore.shared

    // MARK: - Constants

    private enum Layout {
        static let avatarSize: CGFloat = 56
        static let headerSpacing: CGFloat = 14
        static let textSpacing: CGFloat = 2
    }

    enum Strings {
        static let title = NSLocalizedString("My profile", comment: "My profile title")
        static let account = NSLocalizedString("Profile", comment: "Profile section of My profile")
        static let mfa = NSLocalizedString("Two-factor authentication", comment: "Two-factor authentication section of My profile")
        static let notifications = NSLocalizedString("Notifications", comment: "Notifications section of My profile")
        static let devices = NSLocalizedString("My devices", comment: "Devices section of My profile")
        static let on = NSLocalizedString("On (two-factor authentication)", value: "On", comment: "Two-factor authentication on")
        static let off = NSLocalizedString("Off (two-factor authentication)", value: "Off", comment: "Two-factor authentication off")
        static let openHint = NSLocalizedString("Opens %@", comment: "Menu item accessibility hint, with the screen name")
    }

    // MARK: - Body

    var body: some View {
        List {
            header
            Section {
                ForEach(viewModel.sections) { section in
                    NavigationLink { destination(section) } label: { row(section) }
                        .accessibilityHint(String(format: Strings.openHint, title(section)))
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Strings.title)
        .navigationBarTitleDisplayMode(.large)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
    }

    // MARK: - View Components

    private var header: some View {
        Section {
            HStack(spacing: Layout.headerSpacing) {
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .frame(width: Layout.avatarSize, height: Layout.avatarSize)
                    .foregroundStyle(.blue.gradient)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Layout.textSpacing) {
                    Text(store.profile?.displayName ?? "")
                        .font(Typography.title3)
                        .fontWeight(.semibold)
                    if let username = store.profile?.username {
                        Text(username).font(Typography.subheadline).foregroundStyle(.secondary)
                    }
                    if let email = store.profile?.email, !email.isEmpty {
                        Text(email).font(Typography.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func row(_ section: ProfileSection) -> some View {
        HStack {
            ProfileIconTile(icon: icon(section), color: color(section))
            Text(title(section)).font(Typography.body)
            Spacer()
            if section == .mfa, let mfa = viewModel.mfa {
                Text(mfa.enabled ? Strings.on : Strings.off).foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func destination(_ section: ProfileSection) -> some View {
        switch section {
        case .account: AccountView()
        case .mfa: MfaSettingsView()
        case .notifications: NotificationsView()
        case .devices: DevicesView()
        }
    }

    private func title(_ section: ProfileSection) -> String {
        switch section {
        case .account: Strings.account
        case .mfa: Strings.mfa
        case .notifications: Strings.notifications
        case .devices: Strings.devices
        }
    }

    private func icon(_ section: ProfileSection) -> String {
        switch section {
        case .account: "person.fill"
        case .mfa: "lock.fill"
        case .notifications: "bell.fill"
        case .devices: "iphone"
        }
    }

    private func color(_ section: ProfileSection) -> Color {
        switch section {
        case .account: .blue
        case .mfa: .green
        case .notifications: .red
        case .devices: .orange
        }
    }
}

/// The colored square of an icon, as in the menu and the settings of the system.
struct ProfileIconTile: View {
    let icon: String
    let color: Color

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 30, height: 30)
            .background(RoundedRectangle(cornerRadius: 7).fill(color.gradient))
            .accessibilityHidden(true)
    }
}

/// The result of the last change, in red when it failed.
struct ProfileResultText: View {
    let message: String?
    var failed = false

    var body: some View {
        if let message {
            Text(message)
                .font(Typography.footnote)
                .foregroundStyle(failed ? Color.red : Color.green)
        }
    }
}
