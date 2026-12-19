//
//  AppInvitationTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 19/12/2026.
//

import Foundation
import Testing
@testable import carbure

/// What the Share button of the menu sends to a contact.
@Suite("App invitation")
struct AppInvitationTests {

    @Test("A French phone shares the French page of the apps")
    func frenchPage() {
        #expect(AppInvitation(languageCode: "fr").url.absoluteString == "https://carbure.org/applications-mobiles/")
    }

    @Test("The other languages share the English page, carbure.org having only French and English",
          arguments: ["en", "de", "es", "it", "pt", nil])
    func englishPage(languageCode: String?) {
        #expect(AppInvitation(languageCode: languageCode).url.absoluteString == "https://carbure.org/en/applications-mobiles/")
    }

    @Test("The installation guide of the login screen follows the language of the phone")
    func installationPage() {
        #expect(CarbureWebsite.url(of: .installation, languageCode: "fr").absoluteString == "https://carbure.org/installation/")
        #expect(CarbureWebsite.url(of: .installation, languageCode: "de").absoluteString == "https://carbure.org/en/installation/")
    }

    @Test("The invitation has a subject and a message")
    func texts() {
        let invitation = AppInvitation()
        #expect(!invitation.subject.isEmpty)
        #expect(!invitation.message.isEmpty)
    }
}
