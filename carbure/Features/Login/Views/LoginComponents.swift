//
//  LoginComponents.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import SwiftUI

// MARK: - Background

/// The pink gradient behind the login and the first launch.
struct LoginBackground: View {

    private enum Layout {
        static let middleOpacity: Double = 0.8
    }

    var body: some View {
        LinearGradient(
            colors: [Color.pink, Color.pink.opacity(Layout.middleOpacity), Color(.systemBackground)],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

// MARK: - Header

/// The icon of the app, the welcome title and `subtitle`.
struct LoginHeader: View {

    let subtitle: String

    private enum Layout {
        static let appIconSize: CGFloat = 80
        static let appIconCornerRadius: CGFloat = 18
        static let appIconShadowOpacity: Double = 0.2
        static let appIconShadowRadius: CGFloat = 10
        static let appIconShadowY: CGFloat = 5
        static let spacing: CGFloat = 16
        static let titleSpacing: CGFloat = 8
        static let subtitleOpacity: Double = 0.9
    }

    private enum Strings {
        static let welcome = NSLocalizedString("Welcome", comment: "Welcome title")
    }

    var body: some View {
        VStack(spacing: Layout.spacing) {
            appIcon

            VStack(spacing: Layout.titleSpacing) {
                Text(Strings.welcome)
                    .font(Typography.largeTitle)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)

                Text(subtitle)
                    .font(Typography.subheadline)
                    .foregroundStyle(.white.opacity(Layout.subtitleOpacity))
                    // Longer texts wrap: keep the lines centred under the title
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var appIcon: some View {
        Group {
            if let uiImage = UIImage(named: AppData.icon()) {
                Image(uiImage: uiImage)
                    .resizable()
            } else {
                Image(systemName: "app.fill")
                    .resizable()
                    .foregroundStyle(.white)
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

// MARK: - Card

/// The translucent card holding the form.
private struct LoginCard: ViewModifier {

    private enum Layout {
        static let padding: CGFloat = 24
        static let cornerRadius: CGFloat = 24
        static let shadowOpacity: Double = 0.1
        static let shadowRadius: CGFloat = 20
        static let shadowY: CGFloat = 10
    }

    func body(content: Content) -> some View {
        content
            .padding(Layout.padding)
            .background(
                RoundedRectangle(cornerRadius: Layout.cornerRadius)
                    .fill(.ultraThinMaterial)
                    .shadow(
                        color: .black.opacity(Layout.shadowOpacity),
                        radius: Layout.shadowRadius,
                        x: 0,
                        y: Layout.shadowY
                    )
            )
    }
}

extension View {
    /// Show the view in the translucent card of the login.
    func loginCard() -> some View {
        modifier(LoginCard())
    }
}

// MARK: - Labels

/// Title of a field of the form.
struct LoginFieldLabel: View {

    let text: String
    let icon: String

    var body: some View {
        Label(text, systemImage: icon)
            .font(Typography.caption)
            .fontWeight(.medium)
            .foregroundStyle(.secondary)
    }
}

/// Sizes of `LoginActionLabel`, apart as a generic type holds no static property.
private enum ActionLabelLayout {
    static let spacing: CGFloat = 8
    static let height: CGFloat = 50
    static let cornerRadius: CGFloat = 12
}

/// Full-width rounded label shared by the buttons of the form.
struct LoginActionLabel<Content: View>: View {

    let foreground: Color
    let fill: Color
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: ActionLabelLayout.spacing) {
            content
        }
        .font(Typography.headline)
        .foregroundStyle(foreground)
        .frame(maxWidth: .infinity)
        .frame(height: ActionLabelLayout.height)
        .background(
            RoundedRectangle(cornerRadius: ActionLabelLayout.cornerRadius)
                .fill(fill)
        )
    }
}

// MARK: - Demo

/// A small tinted capsule at the bottom of the screen, where the gradient has reached the
/// system background, so pink text stays readable.
struct DemoButton: View {

    let isDisabled: Bool
    let action: () -> Void

    private enum Layout {
        static let horizontalPadding: CGFloat = 14
        static let verticalPadding: CGFloat = 8
        static let backgroundOpacity: Double = 0.12
    }

    private enum Strings {
        static let tryDemo = NSLocalizedString("Try the demo", comment: "Demo mode button")
        static let tryDemoHint = NSLocalizedString("Opens the app with sample data", comment: "Demo mode button accessibility hint")
    }

    var body: some View {
        Button(action: action) {
            Label(Strings.tryDemo, systemImage: "play.circle.fill")
                // Bold: pink on its light tint reaches the 3:1 contrast of large text.
                .font(Typography.label.weight(.bold))
                .foregroundStyle(Color.pink)
                .padding(.horizontal, Layout.horizontalPadding)
                .padding(.vertical, Layout.verticalPadding)
                .background(Capsule().fill(Color.pink.opacity(Layout.backgroundOpacity)))
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Strings.tryDemo)
        .accessibilityHint(Strings.tryDemoHint)
        .accessibilityAddTraits(.isButton)
    }
}
