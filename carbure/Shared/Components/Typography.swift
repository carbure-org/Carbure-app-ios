import SwiftUI

/// Centralized typography tokens used across the app.
/// Use `Typography.<name>` to access fonts (keeps design tokens in one place).
struct Typography {
    private init() {}

    // Centralized font family/name tokens
    private enum FontNames {
        static let futura = "Futura"
        static let futuraBold = "Futura Bold"
        static let futuraMedium = "Futura Medium"
        static let futuraMediumItalic = "Futura Medium Italic"
        static let helveticaNeue = "Helvetica Neue"
    }

    // MARK: - Helpers
    // Factory helpers to avoid repeating Font.custom(...) calls throughout the file.
    private static func futura(_ size: CGFloat) -> Font { Font.custom(FontNames.futura, size: size) }
    private static func futuraBold(_ size: CGFloat) -> Font { Font.custom(FontNames.futuraBold, size: size) }
    private static func futuraMedium(_ size: CGFloat) -> Font { Font.custom(FontNames.futuraMedium, size: size) }
    private static func futuraMediumItalic(_ size: CGFloat) -> Font { Font.custom(FontNames.futuraMediumItalic, size: size) }
    private static func helveticaNeue(_ size: CGFloat) -> Font { Font.custom(FontNames.helveticaNeue, size: size) }

    // Reusable precomputed tokens for identical usages (rationalize duplicates)
    private static let futuraBold12 = futuraBold(12)
    private static let futura12 = futura(12)
    private static let futuraMedium14 = futuraMedium(14)

    // MARK: - Generic
    static let title = Font.title
    static let headline = Font.headline
    static let body = Font.body
    static let caption = Font.caption

    // MARK: - App-specific tokens (mirrors previous file-local Typography enums)
    // Use precomputed tokens where possible to avoid duplication
    static let labelBold = futuraBold12
    static let categoryName = futura(16)
    static let progressBold = futuraBold(16)
    static let amountBold = futuraBold12
    static let amountRegular = futura12

    static let monthName = helveticaNeue(20.0)

    static let editTitle = Font.headline
    static let editButton = Font.body.weight(.medium)

    // Settings
    static let settingTitle = Font.title.bold()
    static let settingSectionTitle = Font.headline
    static let settingBody = Font.body
    static let settingCaption = Font.caption

    // Splash screen
    static let splashTitle = futuraBold(35)
    static let splashVersion = futuraMedium(18)
    static let splashFooter = futuraMedium14
    static let splashBuild = futuraMediumItalic(12)
    static let splashLoadingMessage = futuraMedium14

    // Menu
    static let menuTitle = Font.title2.bold()
    static let menuItemTitle = Font.body

    // Transaction details / rows
    static let icon = Font.title
    static let amount = Font.title2
    static let label = Font.subheadline
    static let detail = Font.caption
    static let rowLabel = Font.system(size: 12)
    static let rowDate = Font.system(size: 10).italic()
    static let rowAmount = Font.system(size: 12, weight: .bold)

    // TransactionView empty state
    static let emptyMessage = Font.system(size: 16, weight: .medium)

    // Insight
    static let insightName = Font.caption
    static let insightAmount = Font.body.weight(.semibold)
    static let sectionTitle = Font.headline.bold()

    // Category list
    static let categoryLabel = Font.custom(FontNames.futuraBold, size: 13)
}
