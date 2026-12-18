//
//  AboutView.swift
//  carbure
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import SwiftUI


// MARK: - About View

/// The About screen of the menu: name, description and version of the app.
struct AboutView: View {

    // MARK: - Constants

    private enum Layout {
        static let appIconSize: CGFloat = 100
        static let appIconCornerRadius: CGFloat = 22
        static let appIconShadowOpacity: Double = 0.15
        static let appIconShadowRadius: CGFloat = 8
        static let appIconShadowY: CGFloat = 4
        static let spacing: CGFloat = 16
        static let infoVerticalPadding: CGFloat = 20
        static let creditsSpacing: CGFloat = 8
        static let creditsVerticalPadding: CGFloat = 8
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
            appInfoSection
            creditsSection
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Strings.title)
        .navigationBarTitleDisplayMode(.large)
    }

    // MARK: - View Components

    private var appInfoSection: some View {
        Section {
            HStack {
                Spacer()
                VStack(spacing: Layout.spacing) {
                    appIconView

                    Text(Strings.appName)
                        .font(Typography.title)
                        .fontWeight(.bold)

                    Text("v\(AppData.version()) (\(AppData.buildVersion()))")
                        .font(Typography.subheadline)
                        .foregroundStyle(.secondary)

                    Text(Strings.description)
                        .font(Typography.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, Layout.infoVerticalPadding)
                Spacer()
            }
        }
    }

    private var creditsSection: some View {
        Section {
            HStack {
                Spacer()
                VStack(spacing: Layout.creditsSpacing) {
                    Text(Strings.credits)
                        .font(Typography.subheadline)

                    Text(Strings.copyright)
                        .font(Typography.caption)
                        .foregroundStyle(.tertiary)
                }
                Spacer()
            }
            .padding(.vertical, Layout.creditsVerticalPadding)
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
}

// MARK: - Preview

#Preview {
    NavigationStack {
        AboutView()
    }
}
