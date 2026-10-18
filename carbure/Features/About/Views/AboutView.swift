//
//  AboutView.swift
//  carbure
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import SwiftUI


// MARK: - About View

/// Écran "À propos" affichant les informations d'application.
///
/// Responsibilities:
/// - Montrer le nom, la description et la version de l'application.
/// - Servir de destination statique depuis le menu.
struct AboutView: View {

    // MARK: - Constants

    private enum Layout {
        static let appIconSize: CGFloat = 100
        static let spacing: CGFloat = 16
    }

    private enum Strings {
        static let title = NSLocalizedString("About", comment: "About screen title")
        static let appName = NSLocalizedString("Carbure", comment: "App name")
        static let description = NSLocalizedString("Take back control of your budget", comment: "About description")
        static let credits = NSLocalizedString("Made with ❤️ by Ludo & Sterenn", comment: "Credits")
        static let copyright = NSLocalizedString("© 2023-2026 All rights reserved", comment: "Copyright notice")
    }

    // MARK: - Body

    var body: some View {
        List {
            // App info section
            Section {
                HStack {
                    Spacer()
                    VStack(spacing: Layout.spacing) {
                        appIconView

                        Text(Strings.appName)
                            .font(.title)
                            .fontWeight(.bold)

                        Text("v\(AppData.version()) (\(AppData.buildVersion()))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Text(Strings.description)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.vertical, 20)
                    Spacer()
                }
            }

            // Credits section
            Section {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Text(Strings.credits)
                            .font(.subheadline)

                        Text(Strings.copyright)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    Spacer()
                }
                .padding(.vertical, 8)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Strings.title)
        .navigationBarTitleDisplayMode(.large)
    }

    // MARK: - View Components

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
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
    }
}
