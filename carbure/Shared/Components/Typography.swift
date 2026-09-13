import SwiftUI

/// Centralized typography tokens used across the app.
/// Use `Typography.<name>` to access fonts (keeps design tokens in one place).
///
/// Every custom font is declared with `relativeTo:`, which is what makes it follow the
/// reader's Dynamic Type setting: a bare `Font.custom(_:size:)` stays frozen at its
/// point size no matter how large the system text size is set.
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
    private static func futura(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        Font.custom(FontNames.futura, size: size, relativeTo: style)
    }
    private static func futuraBold(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        Font.custom(FontNames.futuraBold, size: size, relativeTo: style)
    }
    private static func futuraMedium(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        Font.custom(FontNames.futuraMedium, size: size, relativeTo: style)
    }
    private static func futuraMediumItalic(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        Font.custom(FontNames.futuraMediumItalic, size: size, relativeTo: style)
    }
    private static func helveticaNeue(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        Font.custom(FontNames.helveticaNeue, size: size, relativeTo: style)
    }

    // Reusable precomputed tokens for identical usages (rationalize duplicates)
    private static let futuraBold12 = futuraBold(12, relativeTo: .caption)
    private static let futura12 = futura(12, relativeTo: .caption)
    private static let futuraMedium14 = futuraMedium(14, relativeTo: .footnote)

    // MARK: - Generic
    static let title = Font.title
    static let headline = Font.headline
    static let body = Font.body
    static let caption = Font.caption

    // MARK: - App-specific tokens (mirrors previous file-local Typography enums)
    // Use precomputed tokens where possible to avoid duplication
    static let labelBold = futuraBold12
    static let categoryName = futura(16, relativeTo: .body)
    static let progressBold = futuraBold(16, relativeTo: .body)
    static let amountBold = futuraBold12
    static let amountRegular = futura12

    static let monthName = helveticaNeue(20.0, relativeTo: .title3)

    static let editTitle = Font.headline
    static let editButton = Font.body.weight(.medium)

    // Settings
    static let settingTitle = Font.title.bold()
    static let settingSectionTitle = Font.headline
    static let settingBody = Font.body
    static let settingCaption = Font.caption

    // Splash screen
    static let splashTitle = futuraBold(35, relativeTo: .largeTitle)
    static let splashVersion = futuraMedium(18, relativeTo: .headline)
    static let splashFooter = futuraMedium14
    static let splashBuild = futuraMediumItalic(12, relativeTo: .caption2)
    static let splashLoadingMessage = futuraMedium14

    // Menu
    static let menuTitle = Font.title2.bold()
    static let menuItemTitle = Font.body

    // Transaction details / rows
    // These used `Font.system(size:)`, which is just as frozen as a bare `Font.custom`;
    // the matching text styles scale instead.
    static let icon = Font.title
    static let amount = Font.title2
    static let label = Font.subheadline
    static let detail = Font.caption
    static let rowLabel = Font.caption
    static let rowDate = Font.caption2.italic()
    static let rowAmount = Font.caption.weight(.bold)

    // TransactionView empty state
    static let emptyMessage = Font.callout.weight(.medium)

    // Prominent amount on the transaction detail screen
    static let detailAmount = Font.system(.largeTitle, design: .rounded).weight(.bold)

    // Primary action buttons
    static let actionButton = Font.callout.weight(.semibold)

    // Budget rows
    static let budgetRowName = Font.subheadline.weight(.semibold)
    static let budgetRowAmount = Font.subheadline.weight(.bold)

    // Insight
    static let insightName = Font.caption
    static let insightAmount = Font.body.weight(.semibold)
    static let sectionTitle = Font.headline.bold()

    // Category list
    static let categoryLabel = futuraBold(13, relativeTo: .footnote)
}
