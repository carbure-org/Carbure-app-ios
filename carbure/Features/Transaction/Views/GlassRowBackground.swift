//
//  GlassRowBackground.swift
//  carbure
//
//  Created by Claude Code on December 2026.
//

import SwiftUI

/// Glass card behind a row of the transaction list: a translucent base, a highlight and a
/// gradient border.
struct GlassRowBackground: View {

    let tint: Color

    private enum Layout {
        static let rowCornerRadius: CGFloat = 14
        static let backgroundTopOpacity: Double = 0.9
        static let backgroundBottomOpacity: Double = 0.7
        static let highlightStrongOpacity: Double = 0.3
        static let highlightSoftOpacity: Double = 0.05
        static let borderStrongOpacity: Double = 0.5
        static let borderSoftOpacity: Double = 0.1
        static let borderTintOpacity: Double = 0.2
        static let borderWidth: CGFloat = 0.5
        static let shadowOpacity: Double = 0.1
        static let shadowRadius: CGFloat = 4
        static let shadowYOffset: CGFloat = 2
    }

    var body: some View {
        ZStack {
            // Base glass fill
            RoundedRectangle(cornerRadius: Layout.rowCornerRadius)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(.systemBackground).opacity(Layout.backgroundTopOpacity),
                            Color(.systemBackground).opacity(Layout.backgroundBottomOpacity)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Glass highlight
            RoundedRectangle(cornerRadius: Layout.rowCornerRadius)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(Layout.highlightStrongOpacity),
                            Color.white.opacity(Layout.highlightSoftOpacity),
                            Color.clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                )

            // Glass border
            RoundedRectangle(cornerRadius: Layout.rowCornerRadius)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(Layout.borderStrongOpacity),
                            Color.white.opacity(Layout.borderSoftOpacity),
                            tint.opacity(Layout.borderTintOpacity)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: Layout.borderWidth
                )
        }
        .shadow(color: tint.opacity(Layout.shadowOpacity), radius: Layout.shadowRadius, x: 0, y: Layout.shadowYOffset)
    }
}
