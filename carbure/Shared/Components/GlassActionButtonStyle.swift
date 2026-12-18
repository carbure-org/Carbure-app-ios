//
//  GlassActionButtonStyle.swift
//  carbure
//
//  Created by Ludovic Toinel on 19/12/2026.
//

import SwiftUI

/// Full-width action button on a glass panel of `tint`: the actions of the transaction
/// detail and the bank synchronization.
struct GlassActionButtonStyle: ButtonStyle {

    // MARK: - Constants

    private enum Layout {
        static let height: CGFloat = 46
        static let cornerRadius: CGFloat = 12
        static let baseOpacity: Double = 0.9
        static let trailingBaseOpacity: Double = 0.7
        static let shadowOpacity: Double = 0.3
        static let shadowRadius: CGFloat = 8
        static let shadowOffset: CGFloat = 4
        static let pressedOpacity: Double = 0.85
    }

    // MARK: - Properties

    let tint: Color

    // MARK: - Body

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typography.actionButton)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: Layout.height)
            .background(
                GlassPanel(
                    cornerRadius: Layout.cornerRadius,
                    tint: tint,
                    baseOpacity: Layout.baseOpacity,
                    trailingBaseOpacity: Layout.trailingBaseOpacity
                )
            )
            .shadow(color: tint.opacity(Layout.shadowOpacity), radius: Layout.shadowRadius, x: 0, y: Layout.shadowOffset)
            .opacity(configuration.isPressed ? Layout.pressedOpacity : 1)
    }
}

extension ButtonStyle where Self == GlassActionButtonStyle {
    /// Full-width action button on a glass panel of `tint`.
    static func glassAction(tint: Color) -> GlassActionButtonStyle {
        GlassActionButtonStyle(tint: tint)
    }
}

// MARK: - Preview

#Preview {
    Button {} label: {
        Label("Point", systemImage: "checkmark.square.fill")
    }
    .buttonStyle(.glassAction(tint: .green))
    .padding()
}
