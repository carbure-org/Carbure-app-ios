//
//  BankSyncViewModelTests.swift
//  carbureTests
//
//  Created by Claude Code on December 2026.
//

import XCTest
@testable import carbure

/// The bank synchronization reads the event stream of `GET bank/sync` and succeeds only
/// when the server completed it with no failed account.
@MainActor
final class BankSyncViewModelTests: XCTestCase {

    // MARK: - Fixtures

    private enum Fixtures {
        static let endpoint = "bank/sync"
        static let token = "jwt"
        static let baseURL = "https://carbure.example/api/"
        static let readOnly = #"{"error":"Forbidden - Read-only account","code":403,"error_code":"read_only"}"#
        static let adminOnly = #"{"error":"Forbidden - Administrator only","code":403,"error_code":"admin_only"}"#
    }

    // MARK: - Helpers

    /// A view model talking to `server`, signed in unless `signedIn` is false.
    private func makeSUT(_ server: StubServer, signedIn: Bool = true) -> BankSyncViewModel {
        let network = CarbureNetworkService(session: server.session, baseURL: Fixtures.baseURL)
        if signedIn { network.setSessionToken(Fixtures.token) }
        return BankSyncViewModel(networkService: network, session: server.session)
    }

    private func stream(_ lines: String...) -> String {
        lines.joined(separator: "\n") + "\n"
    }

    private func messages(of sut: BankSyncViewModel) -> [String] {
        sut.logLines.map(\.message)
    }

    // MARK: - Outcome

    func testSync_CompletedWithoutErrorSucceeds() async {
        let server = StubServer()
        server.on("GET", Fixtures.endpoint, json: stream(
            ": heartbeat",
            "data: Syncing Bank",
            "",
            "data: Done Bank",
            "data: Synchronization complete"
        ))
        let sut = makeSUT(server)

        await sut.startSync()

        XCTAssertEqual(sut.syncState, .completed)
        XCTAssertFalse(sut.isSyncing)
        XCTAssertTrue(messages(of: sut).contains("Syncing Bank"))
        XCTAssertFalse(messages(of: sut).contains { $0.contains("heartbeat") })
        XCTAssertEqual(sut.logLines.last?.type, .success)
        let request = server.requests(to: Fixtures.endpoint).first
        XCTAssertEqual(request?.headers["Authorization"], "Bearer \(Fixtures.token)")
        XCTAssertEqual(request?.headers["Accept"], "text/event-stream")
    }

    func testSync_WithAFailedAccountFails() async {
        let server = StubServer()
        server.on("GET", Fixtures.endpoint, json: stream(
            "data: Error syncing Bank: wrong password",
            "data: Synchronization complete"
        ))
        let sut = makeSUT(server)

        await sut.startSync()

        XCTAssertEqual(sut.syncState, .failed)
        XCTAssertTrue(sut.logLines.contains { $0.message.hasPrefix("Error syncing") && $0.type == .error })
        XCTAssertEqual(sut.logLines.last?.type, .error)
    }

    func testSync_StreamClosedBeforeTheEndFails() async {
        let server = StubServer()
        server.on("GET", Fixtures.endpoint, json: stream("data: Syncing Bank"))
        let sut = makeSUT(server)

        await sut.startSync()

        XCTAssertEqual(sut.syncState, .failed)
        XCTAssertEqual(sut.logLines.last?.type, .error)
    }

    func testSync_AlreadyRunningOnlyWarns() async {
        let server = StubServer()
        server.on("GET", Fixtures.endpoint, json: stream("data: Synchronization already in progress"))
        let sut = makeSUT(server)

        await sut.startSync()

        XCTAssertEqual(sut.syncState, .failed)
        XCTAssertEqual(sut.logLines.last?.message, "Synchronization already in progress")
        XCTAssertEqual(sut.logLines.last?.type, .warning)
    }

    func testSync_ReadsThePlainLinesOfAnOlderServer() async {
        let server = StubServer()
        server.on("GET", Fixtures.endpoint, json: stream("Done Banque Épargne", "Synchronization complete"))
        let sut = makeSUT(server)

        await sut.startSync()

        XCTAssertEqual(sut.syncState, .completed)
        XCTAssertTrue(messages(of: sut).contains("Done Banque Épargne"))
    }

    // MARK: - Failures

    func testSync_WithoutASessionFails() async {
        let server = StubServer()
        let sut = makeSUT(server, signedIn: false)

        await sut.startSync()

        XCTAssertEqual(sut.syncState, .failed)
        XCTAssertTrue(server.requests().isEmpty)
        XCTAssertEqual(sut.logLines.last?.type, .error)
    }

    func testSync_RefusedByTheServerFails() async {
        let server = StubServer()
        server.on("GET", Fixtures.endpoint, status: 500, json: #"{"error":"Boom","code":500}"#)
        let sut = makeSUT(server)

        await sut.startSync()

        XCTAssertEqual(sut.syncState, .failed)
        XCTAssertTrue(sut.logLines.last?.message.contains("500") == true)
    }

    func testSync_ForbiddenToAViewerSaysTheAccountIsReadOnly() async {
        let server = StubServer()
        server.on("GET", Fixtures.endpoint, status: 403, json: Fixtures.readOnly)
        let sut = makeSUT(server)

        await sut.startSync()

        XCTAssertEqual(sut.syncState, .failed)
        XCTAssertTrue(sut.logLines.last?.message.contains(BankSyncError.readOnly.localizedDescription) == true)
    }

    func testSync_ForbiddenForAnotherReasonIsAServerError() async {
        let server = StubServer()
        server.on("GET", Fixtures.endpoint, status: 403, json: Fixtures.adminOnly)
        let sut = makeSUT(server)

        await sut.startSync()

        XCTAssertEqual(sut.syncState, .failed)
        XCTAssertTrue(sut.logLines.last?.message.contains("403") == true)
    }

    func testSync_ToAnUnreachableServerFails() async {
        let server = StubServer()
        server.goOffline()
        let sut = makeSUT(server)

        await sut.startSync()

        XCTAssertEqual(sut.syncState, .failed)
        XCTAssertEqual(sut.logLines.last?.type, .error)
    }

    // MARK: - Cancellation

    func testCancel_WithoutASyncDoesNothing() {
        let sut = makeSUT(StubServer())

        sut.cancelSync()

        XCTAssertEqual(sut.syncState, .idle)
        XCTAssertTrue(sut.logLines.isEmpty)
    }

    // MARK: - Messages

    func testLogType_FollowsThePrefixOfTheMessage() {
        XCTAssertEqual(BankSyncViewModel.logType(of: "Error syncing Bank"), .error)
        XCTAssertEqual(BankSyncViewModel.logType(of: "Bank message: confirm"), .warning)
        XCTAssertEqual(BankSyncViewModel.logType(of: "Waiting for a validation"), .warning)
        XCTAssertEqual(BankSyncViewModel.logType(of: "Done Bank"), .success)
        XCTAssertEqual(BankSyncViewModel.logType(of: "Syncing Bank"), .info)
    }

    func testErrors_HaveAMessage() {
        let errors: [BankSyncError] = [.notAuthenticated, .invalidURL, .invalidResponse, .serverError(statusCode: 502), .readOnly]
        for error in errors {
            XCTAssertFalse(error.localizedDescription.isEmpty)
        }
        XCTAssertTrue(BankSyncError.serverError(statusCode: 502).localizedDescription.contains("502"))
    }
}
