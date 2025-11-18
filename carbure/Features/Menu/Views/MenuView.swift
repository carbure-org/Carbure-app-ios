//
//  SideMenuView.swift
//  carbure
//
//  Created by Ludovic Toinel on 05/11/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

// MARK: - Menu Item Model

/// Représente une entrée du menu latéral.
///
/// - Note: utilisé pour construire la liste des destinations.
struct MenuItem: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let destination: AnyView
}

// MARK: - Side Menu View

/// Menu latéral (side menu) présentant les destinations globales.
///
/// Responsibilities:
/// - Afficher les items de menu et gérer la navigation vers les écrans.
/// - Fournir des hints/accessibilité pour les interactions.
struct MenuView: View {
    /// Menu latéral (side menu) présentant les destinations globales.
    ///
    /// Responsibilities:
    /// - Afficher les items de menu et gérer la navigation vers les écrans.
    /// - Fournir des hints/accessibilité pour les interactions

    // MARK: - Properties

    @Binding var isShowing: Bool

    // MARK: - Constants

    private enum Layout {
        static let menuWidth: CGFloat = 280
        static let itemPadding: CGFloat = 16
        static let itemSpacing: CGFloat = 8
        static let iconSize: CGFloat = 24
        static let cornerRadius: CGFloat = 12
        static let overlayOpacity: Double = 0.3
    }

    private enum Strings {
        static var menuTitle: String { NSLocalizedString("Menu", comment: "Menu title") }
        static var settings: String { NSLocalizedString("Settings", comment: "Settings menu item") }
        static var about: String { NSLocalizedString("About", comment: "About menu item") }
        static var closeMenu: String { NSLocalizedString("Close menu", comment: "Close menu accessibility label") }
        static var closeMenuHint: String { NSLocalizedString("Tap to close the side menu", comment: "Close menu accessibility hint") }
        static var openHint: String { NSLocalizedString("Open hint prefix", comment: "Open accessibility hint prefix") }
        static var logout: String { NSLocalizedString("Logout", comment: "Logout menu item") }
    }

    // MARK: - Computed Properties

    private var menuItems: [MenuItem] {
        [
            MenuItem(
                icon: "gearshape.fill",
                title: Strings.settings,
                destination: AnyView(SettingView())
            ),
            MenuItem(
                icon: "info.circle.fill",
                title: Strings.about,
                destination: AnyView(AboutView())
            ),
            MenuItem(
                icon: "rectangle.portrait.and.arrow.right",
                title: Strings.logout,
                destination: AnyView(LogoutView())
            )
        ]
    }

    // MARK: - Body

    var body: some View {
        ZStack(alignment: .leading) {
            if isShowing {
                overlayView

                NavigationStack {
                    menuContentView
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .ignoresSafeArea()
        .animation(.easeInOut, value: isShowing)
    }

    // MARK: - View Components

    private var overlayView: some View {
        Color.black
            .opacity(Layout.overlayOpacity)
            .ignoresSafeArea()
            .onTapGesture {
                isShowing = false
            }
            .accessibilityLabel(Strings.closeMenu)
            .accessibilityHint(Strings.closeMenuHint)
    }

    private var menuContentView: some View {
        VStack(alignment: .leading, spacing: 0) {
            menuHeaderView
            Divider()
                .background(Color.white.opacity(0.3))
            menuListView
            Spacer()
        }
        .frame(minWidth: Layout.menuWidth, maxWidth: Layout.menuWidth, maxHeight: .infinity, alignment: .top)
        .background(Color.black)
        .transition(.move(edge: .leading))
    }

    private var menuHeaderView: some View {
        Text(Strings.menuTitle)
            .font(Typography.menuTitle)
            .foregroundColor(.white)
            .padding(Layout.itemPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }

    private var menuListView: some View {
        ForEach(menuItems) { item in
            NavigationLink {
                item.destination
                    .onAppear {
                        isShowing = false
                    }
            } label: {
                menuItemRow(item: item)
            }
            .buttonStyle(PlainButtonStyle())
        }
    }

    private func menuItemRow(item: MenuItem) -> some View {
        HStack(spacing: Layout.itemPadding) {
            Image(systemName: item.icon)
                .font(.system(size: Layout.iconSize))
                .frame(width: Layout.iconSize, height: Layout.iconSize)
                .foregroundColor(.white)

            Text(item.title)
                .font(Typography.menuItemTitle)
                .foregroundColor(.white)

            Spacer()

            Image(systemName: SystemImage.chevronRight)
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
        }
        .padding(Layout.itemPadding)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item.title)
        .accessibilityHint("\(Strings.openHint) \(item.title)")
    }
}
