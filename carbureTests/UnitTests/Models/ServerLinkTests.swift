//
//  ServerLinkTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on October 2026.
//

import XCTest
@testable import carbure

final class ServerLinkTests: XCTestCase {

    private func link(_ string: String) -> ServerLink? {
        URL(string: string).flatMap(ServerLink.init(url:))
    }

    func testLink_ReadsTheServerAndTheUser() {
        let link = link("https://carbure.org/app/?server=https%3A%2F%2Fcarbure.example.com%2Fapi&user=bob")
        XCTAssertEqual(link?.serverURL, "https://carbure.example.com/api/")
        XCTAssertEqual(link?.username, "bob")
    }

    func testLink_AcceptsAPathWithoutSlashAndALocalServer() {
        let link = link("https://www.carbure.org/app?server=http://192.168.1.10:3002/api/")
        XCTAssertEqual(link?.serverURL, "http://192.168.1.10:3002/api/")
        XCTAssertNil(link?.username)
    }

    func testLink_RefusesOtherSitesPathsAndServers() {
        XCTAssertNil(link("https://evil.org/app/?server=https://a.example.com/"))
        XCTAssertNil(link("http://carbure.org/app/?server=https://a.example.com/"))
        XCTAssertNil(link("https://carbure.org/docs/?server=https://a.example.com/"))
        XCTAssertNil(link("https://carbure.org/app/"))
        XCTAssertNil(link("https://carbure.org/app/?server=javascript:alert(1)"))
        XCTAssertNil(link("https://carbure.org/app/?server=ftp://a.example.com/"))
    }

    func testLink_RefusesAServerHidingItsHostBehindCredentials() {
        XCTAssertNil(link("https://carbure.org/app/?server=https%3A%2F%2Fcarbure.org%40evil.example.com%2Fapi%2F"))
        XCTAssertFalse(ServerConfiguration.isValidServerURL("http://user:secret@192.168.1.10/api/"))
        XCTAssertTrue(ServerConfiguration.isValidServerURL("http://192.168.1.10:3002/api/"))
    }
}
