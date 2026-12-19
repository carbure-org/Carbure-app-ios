//
//  CarbureWebsite.swift
//  carbure
//
//  Created by Ludovic Toinel on 19/12/2026.
//

import Foundation

/// Pages of carbure.org opened or shared by the app, in French for a French phone and in
/// English otherwise (the only languages of the site).
enum CarbureWebsite {

    // MARK: - Pages

    enum Page: String {
        /// The iPhone and Android apps, with their store links.
        case mobileApps = "applications-mobiles/"
        /// How to install a Carbure server.
        case installation = "installation/"
    }

    // MARK: - Constants

    private enum Address {
        static let french = "https://carbure.org/"
        static let english = "https://carbure.org/en/"
        static let frenchLanguageCode = "fr"
    }

    // MARK: - URLs

    /// - Parameters:
    ///   - page: The page to open.
    ///   - languageCode: Language of the phone; the current one in the app.
    static func url(of page: Page, languageCode: String? = Locale.current.language.languageCode?.identifier) -> URL {
        let base = languageCode == Address.frenchLanguageCode ? Address.french : Address.english
        // The site address and the page paths are constant, valid URLs.
        return URL(string: base + page.rawValue) ?? URL(fileURLWithPath: "/")
    }
}
