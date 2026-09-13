//
//  GlassPanel.swift
//  carbure
//
//  Created by Ludovic Toinel on September 2026.
//

import SwiftUI

/// The frosted-glass backdrop shared by the insight tiles and the credit chart:
/// a tinted base, a highlight running off the top-left, and a gradient border.
///
/// It replaces three hand-copied `ZStack`s of nested `RoundedRectangle`s.
struct GlassPanel: View {

    // MARK: - Constants

    private enum Style {
        static let highlightStrong: Double = 0.4
        static let highlightSoft: Double = 0.1
        static let borderStrong: Double = 0.55
        static let borderSoft: Double = 0.15
        static let borderTint: Double = 0.3
        static let borderWidth: CGFloat = 1
    }

    // MARK: - Properties

    /// Corner radius of every layer.
    let cornerRadius: CGFloat
    /// Colour the panel is tinted with.
    let tint: Color
    /// Opacity of the tint at the top-left of the base gradient.
    let baseOpacity: Double
    /// Opacity of the tint at the bottom-right of the base gradient.
    let trailingBaseOpacity: Double

    // MARK: - Body

    var body: some View {
        ZStack {
            base
            highlight
            border
        }
    }

    // MARK: - View Components

    private var base: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(
                LinearGradient(
                    colors: [tint.opacity(baseOpacity), tint.opacity(trailingBaseOpacity)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
    }

    private var highlight: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(
                LinearGradient(
                    colors: [
                        Color.white.opacity(Style.highlightStrong),
                        Color.white.opacity(Style.highlightSoft),
                        Color.clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .center
                )
            )
    }

    private var border: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .strokeBorder(
                LinearGradient(
                    colors: [
                        Color.white.opacity(Style.borderStrong),
                        Color.white.opacity(Style.borderSoft),
                        tint.opacity(Style.borderTint)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: Style.borderWidth
            )
    }
}
