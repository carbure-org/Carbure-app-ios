//
//  AppInvitation.swift
//  carbure
//
//  Created by Ludovic Toinel on 19/12/2026.
//

import Foundation

/// What the Share button of the menu sends to a contact to make the app known: a short
/// message and the page of the apps on carbure.org, which links to the App Store and
/// Google Play so the contact may have an iPhone or an Android phone.
///
/// Nothing of the user's account or server is shared.
struct AppInvitation {

    // MARK: - Constants

    private enum Pages {
        static let french = "https://carbure.org/applications-mobiles/"
        static let english = "https://carbure.org/en/applications-mobiles/"
        static let frenchLanguageCode = "fr"
    }

    // MARK: - Properties

    /// The page of the apps, in French for a French phone, in English otherwise (the
    /// only languages of carbure.org).
    let url: URL
    let subject = NSLocalizedString("Carbure, the app to manage your budget", comment: "Subject of the message sharing the app (e.g. email)")
    let message = NSLocalizedString("I manage my budget with Carbure: free, without ads, and my data stays on my own server. The iPhone and Android apps:", comment: "Message sharing the app with a contact, followed by the link")

    // MARK: - Initialization

    /// - Parameter languageCode: Language of the phone; the current one in the app.
    init(languageCode: String? = Locale.current.language.languageCode?.identifier) {
        let page = languageCode == Pages.frenchLanguageCode ? Pages.french : Pages.english
        // Both pages are constant, valid URLs.
        url = URL(string: page) ?? URL(fileURLWithPath: "/")
    }
}
