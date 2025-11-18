import SwiftUI

/// Reusable liquid glass style modifier to apply a frosted translucent background
struct LiquidGlassModifier: ViewModifier {
    let baseColor: Color
    private enum Layout { static let cornerRadius: CGFloat = 16; static let innerLineWidth: CGFloat = 1.5 }
    func body(content: Content) -> some View {
        content
            .padding(12)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: Layout.cornerRadius)
                        .fill(baseColor.opacity(0.10))
                    RoundedRectangle(cornerRadius: Layout.cornerRadius)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: Layout.cornerRadius)
                        .stroke(
                            LinearGradient(colors: [baseColor.opacity(0.5), baseColor.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: Layout.innerLineWidth
                        )
                }
            )
            .shadow(color: baseColor.opacity(0.15), radius: 8, x: 0, y: 4)
            .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

extension View {
    func liquidGlass(baseColor: Color) -> some View { modifier(LiquidGlassModifier(baseColor: baseColor)) }
}
