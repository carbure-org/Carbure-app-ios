//
//  AppearanceSection.swift
//  carbure
//
//  Created by Ludovic Toinel on October 2026.
//

import SwiftUI

/// Section of My profile choosing the display theme: system, light or dark.
struct AppearanceSection: View {

    @EnvironmentObject private var themeViewModel: ThemeViewModel

    private enum Layout {
        static let iconWidth: CGFloat = 24
        static let rowSpacing: CGFloat = 12
    }

    private enum Strings {
        static let title = NSLocalizedString("Appearance", comment: "Appearance settings section title")
        static let description = NSLocalizedString(
            "System follows the appearance of your device. The theme is saved in your profile and shared with the web portal.",
            comment: "Appearance settings section footer"
        )
        static let selectHint = NSLocalizedString("Applies this theme to the app", comment: "Theme option accessibility hint")
    }

    var body: some View {
        Section {
            ForEach(AppTheme.allCases) { theme in
                themeRow(theme)
            }
        } header: {
            Text(Strings.title)
        } footer: {
            footer
        }
    }

    private var footer: some View {
        VStack(alignment: .leading) {
            if let error = themeViewModel.saveError {
                Text(error).foregroundStyle(.orange)
            }
            Text(Strings.description)
        }
    }

    private func themeRow(_ theme: AppTheme) -> some View {
        let isSelected = themeViewModel.theme == theme
        return Button {
            Task { await themeViewModel.select(theme) }
        } label: {
            HStack(spacing: Layout.rowSpacing) {
                Image(systemName: theme.iconName)
                    .font(Typography.settingBody)
                    .foregroundStyle(.indigo)
                    .frame(width: Layout.iconWidth)
                Text(theme.title)
                    .font(Typography.body)
                    .foregroundStyle(.primary)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.pink)
                }
            }
        }
        .tint(.primary)
        .disabled(themeViewModel.isSaving)
        .accessibilityLabel(theme.title)
        .accessibilityHint(Strings.selectHint)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
