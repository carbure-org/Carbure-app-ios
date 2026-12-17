//
//  MenuView.swift
//  carbure
//
//  Created by Ludovic Toinel on 05/11/2023.
//  Refactored to modern SwiftUI: February 2026
//

import SwiftUI

// MARK: - Menu Destination

/// Navigation destinations available from the menu.
enum MenuDestination: String, CaseIterable, Identifiable {
    case trend
    case bankSync
    case settings
    case about
    case logout

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .trend: return SystemImage.trendChart
        case .bankSync: return "arrow.triangle.2.circlepath"
        case .settings: return "gearshape.fill"
        case .about: return "info.circle.fill"
        case .logout: return "rectangle.portrait.and.arrow.right"
        }
    }

    var title: String {
        switch self {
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
    @ObservedObject private var userAccess = UserAccess.shared

    // MARK: - Constants

    private enum Layout {
        static let iconContainerSize: CGFloat = 36
        static let iconSize: CGFloat = 18
        static let appIconSize: CGFloat = 60
    }

    private enum Strings {
        static var appName: String { NSLocalizedString("Carbure", comment: "App name") }
        static var menuTitle: String { NSLocalizedString("Menu", comment: "Menu title") }
        static var close: String { NSLocalizedString("Close", comment: "Close button") }
        static var menuDescription: String { NSLocalizedString("Take back control of your budget", comment: "App slogan in menu") }
        static var readOnlyAccount: String { NSLocalizedString("Read-only account", comment: "Menu header, role viewer") }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List {
                headerSection
                menuSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle(Strings.menuTitle)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(Strings.close) {
                        isShowing = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    // MARK: - View Components

    private var headerSection: some View {
        Section {
            HStack(spacing: 16) {
                appIconView

                VStack(alignment: .leading, spacing: 4) {
                    Text(Strings.appName)
                        .font(.title2)
                        .fontWeight(.bold)

                    Text(Strings.menuDescription)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text("v\(AppData.version()) (\(AppData.buildVersion()))")
                        .font(.caption)
                        .foregroundStyle(.tertiary)

                    if userAccess.isReadOnly {
                        Label(Strings.readOnlyAccount, systemImage: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()
            }
            .padding(.vertical, 8)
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
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }

    private var menuSection: some View {
        Section {
            ForEach(MenuDestination.visible(readOnly: userAccess.isReadOnly)) { destination in
                NavigationLink {
                    destinationView(for: destination)
                } label: {
                    menuItemLabel(for: destination)
                }
            }
        }
    }

    private func menuItemLabel(for destination: MenuDestination) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(destination.color.gradient)
                    .frame(width: Layout.iconContainerSize, height: Layout.iconContainerSize)

                Image(systemName: destination.icon)
                    .font(.system(size: Layout.iconSize, weight: .semibold))
                    .foregroundStyle(.white)
            }

            Text(destination.title)
                .font(.body)
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func destinationView(for destination: MenuDestination) -> some View {
        switch destination {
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
    MenuContentView(isShowing: .constant(true))
}
