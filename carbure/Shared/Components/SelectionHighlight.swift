//
//  SelectionHighlight.swift
//  carbure
//
//  Created by Ludovic Toinel on December 2026.
//

import SwiftUI

/// Outlines the row whose detail is shown next to the list (iPad split view).
///
/// Callers apply it only to side-by-side lists: the sidebar column itself reports a
/// compact size class, so it cannot tell on its own.
private struct SelectionHighlight: ViewModifier {

    // MARK: - Properties

    let isSelected: Bool
    let cornerRadius: CGFloat

    // MARK: - Constants

    private enum Style {
        static let lineWidth: CGFloat = 2
    }

    // MARK: - Body

    func body(content: Content) -> some View {
        content
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .strokeBorder(Color.pink, lineWidth: Style.lineWidth)
                }
            }
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

extension View {
    /// Outlines the view when it is the row shown in the split view's detail column.
    func selectionHighlight(_ isSelected: Bool, cornerRadius: CGFloat) -> some View {
        modifier(SelectionHighlight(isSelected: isSelected, cornerRadius: cornerRadius))
    }
}
