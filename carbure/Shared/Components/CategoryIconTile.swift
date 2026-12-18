//
//  CategoryIconTile.swift
//  carbure
//
//  Created by Ludovic Toinel on 19/12/2026.
//

import SwiftUI

/// The icon of a category, white on a glass tile of its colour: in the transaction and
/// budget rows, and large on the transaction detail.
struct CategoryIconTile: View {

    // MARK: - Constants

    private enum Style {
        static let baseOpacity: Double = 0.8
        static let trailingBaseOpacity: Double = 0.6
    }

    // MARK: - Properties

    let icon: String
    let color: Color
    /// Side of the tile.
    let size: CGFloat
    let iconSize: CGFloat
    let cornerRadius: CGFloat
    /// Whether the tile has its gradient border, for the large tile.
    var bordered = false

    // MARK: - Body

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: iconSize, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                GlassPanel(
                    cornerRadius: cornerRadius,
                    tint: color,
                    baseOpacity: Style.baseOpacity,
                    trailingBaseOpacity: Style.trailingBaseOpacity,
                    bordered: bordered
                )
            )
            .accessibilityHidden(true)
    }
}

// MARK: - Preview

#Preview {
    HStack {
        CategoryIconTile(icon: "cart.fill", color: .green, size: 44, iconSize: 20, cornerRadius: 12)
        CategoryIconTile(icon: "house.fill", color: .blue, size: 60, iconSize: 28, cornerRadius: 16, bordered: true)
    }
    .padding()
}
