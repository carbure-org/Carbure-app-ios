//
//  AppearanceTests.swift
//  carbureTests
//
//  Created by Claude Code on December 2026.
//

import Testing
import UIKit
@testable import carbure

/// Colors of the categories and information of the bundle.
@Suite("Appearance and bundle")
struct AppearanceTests {

    // MARK: - Helpers

    private static func luminance(of color: UIColor) -> CGFloat {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return 0.2126 * red + 0.7152 * green + 0.0722 * blue
    }

    // MARK: - Colors

    @Test("A dark color is lightened in dark mode only")
    func darkModeLightensDarkColors() {
        let color = UIColor.getCustomColor(color: "darkGray")
        let light = color.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
        let dark = color.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark))

        #expect(Self.luminance(of: dark) > Self.luminance(of: light))
    }

    @Test("A light color is left as it is in dark mode")
    func darkModeKeepsLightColors() {
        let white = UIColor.white.lightenedForDarkMode()

        #expect(Self.luminance(of: white) == Self.luminance(of: .white))
    }

    // MARK: - Bundle

    @Test("A bundle without its information gives the fallback values")
    func bundleFallbacks() throws {
        let bundle = try #require(Bundle(path: NSTemporaryDirectory()))

        #expect(AppData.icon(in: bundle) == "AppIcon")
        #expect(AppData.version(in: bundle) == "1.0.0")
        #expect(AppData.buildVersion(in: bundle) == "1")
    }

    @Test("The app gives its version and build")
    func appVersion() {
        #expect(!AppData.version().isEmpty)
        #expect(!AppData.buildVersion().isEmpty)
        #expect(!AppData.icon().isEmpty)
    }
}
