//
//  UserAccessTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 17/12/2026.
//

import XCTest
@testable import carbure

@MainActor
final class UserAccessTests: XCTestCase {

    func testRole_OnlyAViewerIsReadOnly() {
        XCTAssertTrue(UserAccess.isReadOnly(role: "viewer"))
        XCTAssertFalse(UserAccess.isReadOnly(role: "member"))
        XCTAssertFalse(UserAccess.isReadOnly(role: "admin"))
        XCTAssertFalse(UserAccess.isReadOnly(role: nil))
    }

    func testProfile_ReadsTheRole() throws {
        let decoder = JSONDecoder()
        let viewer = try decoder.decode(UserProfile.self, from: Data(#"{"id":4,"is_admin":0,"role":"viewer","theme":null}"#.utf8))
        XCTAssertEqual(viewer.role, "viewer")
        let older = try decoder.decode(UserProfile.self, from: Data(#"{"id":4,"is_admin":1}"#.utf8))
        XCTAssertNil(older.role)
    }

    func testAccess_FollowsTheProfileARefusedWriteAndTheSession() {
        let sut = UserAccess()
        sut.update(role: "viewer")
        XCTAssertTrue(sut.isReadOnly)
        sut.update(role: "member")
        XCTAssertFalse(sut.isReadOnly)
        sut.markReadOnly()
        XCTAssertTrue(sut.isReadOnly)
        sut.sessionEnded()
        XCTAssertFalse(sut.isReadOnly)
    }

    func testServerError_OnlyTheReadOnlyCodeIsARefusalOfAViewer() throws {
        let url = try XCTUnwrap(URL(string: "https://carbure.example/api/budget"))
        let forbidden = HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil)

        let readOnly = ServerError(response: forbidden, data: Data(#"{"error":"Forbidden - Read-only account","code":403,"error_code":"read_only"}"#.utf8))
        XCTAssertEqual(readOnly?.isReadOnly, true)
        XCTAssertEqual(readOnly?.message, "Forbidden - Read-only account")

        let adminOnly = ServerError(response: forbidden, data: Data(#"{"error":"Forbidden - Administrator only","code":403,"error_code":"admin_only"}"#.utf8))
        XCTAssertEqual(adminOnly?.isReadOnly, false)
        XCTAssertEqual(ServerError(response: forbidden, data: Data("<html>403</html>".utf8))?.isReadOnly, false)
    }

    func testMenu_AViewerDoesNotSeeTheBankSync() {
        XCTAssertFalse(MenuDestination.visible(readOnly: true).contains(.bankSync))
        XCTAssertTrue(MenuDestination.visible(readOnly: true).contains(.settings))
        XCTAssertEqual(MenuDestination.visible(readOnly: false), MenuDestination.allCases)
    }
}
