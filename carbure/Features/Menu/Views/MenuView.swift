//
//  MenuView.swift
//  carbure
//
//  Created by Ludovic Toinel on 05/11/2023.
//

import SwiftUI

// MARK: - Menu Destination

/// Navigation destinations available from the menu.
enum MenuDestination: String, CaseIterable, Identifiable {
    case profile
    case trend
    case bankSync
    case settings
    case about
    case logout

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .profile: return "person.fill"
        case .trend: return SystemImage.trendChart
        case .bankSync: return "arrow.triangle.2.circlepath"
        case .settings: return "gearshape.fill"
        case .about: return "info.circle.fill"
        case .logout: return "rectangle.portrait.and.arrow.right"
        }
    }

    var title: String {
        switch self {
        case .profile: return NSLocalizedString("My profile", comment: "My profile title")
        case .trend: return NSLocalizedString("Trend", comment: "Trend menu item")
        case .bankSync: return NSLocalizedString("Sync", comment: "Bank sync menu item")
        case .settings: return NSLocalizedString("Settings", comment: "Settings menu item")
        case .about: return NSLocalizedString("About", comment: "About menu item")
        case .logout: return NSLocalizedString("Logout", comment: "Logout menu item")
        }
    }

    /// Whether the destination writes, so is hidden from a read-only member.
    var writes: Bool { self == .bankSync }

    /// The destinations shown to the user, without the ones that write for a read-only member.
    static func visible(readOnly: Bool) -> [MenuDestination] {
        allCases.filter { !readOnly || !$0.writes }
    }

    var color: Color {
        switch self {
        case .profile: return .blue
        case .trend: return .orange
        case .bankSync: return .green
        case .settings: return .blue
        case .about: return .purple
        case .logout: return .red
        }
    }
}

// MARK: - Menu Content View

/// Full-screen menu view with iOS-style navigation.
struct MenuContentView: View {

    // MARK: - Properties

    @Binding var isShowing: Bool
    /// Screens pushed on the menu, e.g. the bank sync opened by a Siri shortcut.
    @Binding var path: [MenuDestination]
    @ObservedObject private var userAccess = UserAccess.shared
    @ObservedObject private var profiles = ProfileStore.shared

    // MARK: - Constants

    private enum Layout {
        static let iconContainerSize: CGFloat = 36
        static let iconSize: CGFloat = 18
        static let appIconSize: CGFloat = 60
        static let appIconCornerRadius: CGFloat = 14
        static let appIconShadowOpacity: Double = 0.1
        static let appIconShadowRadius: CGFloat = 4
        static let appIconShadowY: CGFloat = 2
        static let headerSpacing: CGFloat = 16
        static let headerTextSpacing: CGFloat = 4
        static let headerVerticalPadding: CGFloat = 8
        static let itemSpacing: CGFloat = 14
        static let itemIconCornerRadius: CGFloat = 8
        static let itemVerticalPadding: CGFloat = 4
    }

    private enum Strings {
        static var appName: String { NSLocalizedString("Carbure", comment: "App name") }
        static var menuTitle: String { NSLocalizedString("Menu", comment: "Menu title") }
        static var close: String { NSLocalizedString("Close", comment: "Close button") }
        static var closeHint: String { NSLocalizedString("Closes the menu", comment: "Menu close button accessibility hint") }
        static var openItemHint: String { NSLocalizedString("Opens %@", comment: "Menu item accessibility hint, with the screen name") }
        static var menuDescription: String { NSLocalizedString("Take back control of your budget", comment: "App slogan in menu") }
        static var readOnlyAccount: String { NSLocalizedString("Read-only account", comment: "Menu header, role viewer") }
        static var share: String { NSLocalizedString("Share Carbure", comment: "Menu item sharing the app with contacts") }
        static var shareHint: String { NSLocalizedString("Recommends the app to your contacts", comment: "Share menu item accessibility hint") }
    }

    private enum ShareItem {
        static let icon = "square.and.arrow.up"
        static let color = Color.pink
    }

    // MARK: - Properties (Sharing)

    private let invitation = AppInvitation()

    // MARK: - Body

    var body: some View {
        NavigationStack(path: $path) {
            List {
                headerSection
                menuSection
                shareSection
            }
            .navigationDestination(for: MenuDestination.self) { destinationView(for: $0) }
            .listStyle(.insetGrouped)
            .navigationTitle(Strings.menuTitle)
            .navigationBarTitleDisplayMode(.large)
            .toolbar { closeButton }
            .task { await profiles.loadIfNeeded() }
        }
    }

    // MARK: - View Components

    private var closeButton: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button(Strings.close) {
                isShowing = false
            }
            .fontWeight(.semibold)
            .accessibilityLabel(Strings.close)
            .accessibilityHint(Strings.closeHint)
        }
    }

    private var headerSection: some View {
        Section {
            HStack(spacing: Layout.headerSpacing) {
                appIconView

                VStack(alignment: .leading, spacing: Layout.headerTextSpacing) {
                    Text(Strings.appName)
                        .font(Typography.title2)
                        .fontWeight(.bold)

                    Text(Strings.menuDescription)
                        .font(Typography.subheadline)
                        .foregroundStyle(.secondary)

                    Text("v\(AppData.version()) (\(AppData.buildVersion()))")
                        .font(Typography.caption)
                        .foregroundStyle(.tertiary)

                    if userAccess.isReadOnly {
                        Label(Strings.readOnlyAccount, systemImage: "lock.fill")
                            .font(Typography.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()
            }
            .padding(.vertical, Layout.headerVerticalPadding)
        }
    }

    private var appIconView: some View {
        Group {
            if let uiImage = UIImage(named: AppData.icon()) {
                Image(uiImage: uiImage)
                    .resizable()
            } else {
                Image(systemName: "app.fill")
                    .resizable()
                    .foregroundStyle(.pink)
            }
        }
        .frame(width: Layout.appIconSize, height: Layout.appIconSize)
        .clipShape(RoundedRectangle(cornerRadius: Layout.appIconCornerRadius))
        .shadow(
            color: .black.opacity(Layout.appIconShadowOpacity),
            radius: Layout.appIconShadowRadius,
            x: 0,
            y: Layout.appIconShadowY
        )
    }

    private var menuSection: some View {
        Section {
            ForEach(MenuDestination.visible(readOnly: userAccess.isReadOnly)) { destination in
                NavigationLink(value: destination) {
                    menuItemLabel(for: destination)
                }
                .accessibilityLabel(destination.title)
                .accessibilityHint(String(format: Strings.openItemHint, destination.title))
            }
        }
    }

    /// Opens the share sheet with a message and the page of the apps, to make Carbure known.
    private var shareSection: some View {
        Section {
            ShareLink(
                item: invitation.url,
                subject: Text(invitation.subject),
                message: Text(invitation.message),
                preview: SharePreview(Strings.appName, image: shareIcon)
            ) {
                menuItemLabel(title: Strings.share, icon: ShareItem.icon, color: ShareItem.color)
            }
            .foregroundStyle(.primary)
            .accessibilityLabel(Strings.share)
            .accessibilityHint(Strings.shareHint)
        }
    }

    /// The app icon, shown by the share sheet above its choices.
    private var shareIcon: Image {
        UIImage(named: AppData.icon()).map(Image.init(uiImage:)) ?? Image(systemName: ShareItem.icon)
    }

    /// The profile shows the name of the user, above "My profile".
    private func menuItemLabel(for destination: MenuDestination) -> some View {
        let name = destination == .profile ? profiles.profile.map(\.displayName).flatMap { $0.isEmpty ? nil : $0 } : nil
        return menuItemLabel(
            title: name ?? destination.title,
            subtitle: name == nil ? nil : destination.title,
            icon: destination.icon,
            color: destination.color
        )
    }

    private func menuItemLabel(title: String, subtitle: String? = nil, icon: String, color: Color) -> some View {
        HStack(spacing: Layout.itemSpacing) {
            ZStack {
                RoundedRectangle(cornerRadius: Layout.itemIconCornerRadius)
                    .fill(color.gradient)
                    .frame(width: Layout.iconContainerSize, height: Layout.iconContainerSize)

                Image(systemName: icon)
                    .font(.system(size: Layout.iconSize, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading) {
                Text(title)
                    .font(Typography.body)
                if let subtitle {
                    Text(subtitle)
                        .font(Typography.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, Layout.itemVerticalPadding)
    }

    @ViewBuilder
    private func destinationView(for destination: MenuDestination) -> some View {
        switch destination {
        case .profile:
            ProfileView()
        case .trend:
            TrendView()
        case .bankSync:
            BankSyncView()
        case .settings:
            SettingView()
        case .about:
            AboutView()
        case .logout:
            LogoutView()
        }
    }
}

// MARK: - Preview

#Preview("Menu") {
    MenuContentView(isShowing: .constant(true), path: .constant([]))
}
