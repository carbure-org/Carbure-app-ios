//
//  DataChangesTests.swift
//  carbureTests
//
//  Created by Claude Code on December 2026.
//

import Foundation
import Testing
@testable import carbure

/// The change markers of the server (`X-Carbure-Changes`, `X-Carbure-Changed`): how they
/// are read, and which data they make the app reload.
@Suite("Data changes")
struct DataChangesTests {

    // MARK: - Helpers

    private static func response(_ headers: [String: String]) throws -> HTTPURLResponse {
        let url = try #require(URL(string: "https://carbure.example/api/budget"))
        return try #require(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: headers))
    }

    // MARK: - Headers

    @Test("The versions of the header are read, unknown kinds and bad items skipped")
    func versionsHeader() {
        let versions = DataChangeReport.versions(in: "accounts=52, budgets=97,categories=17, future=3, insights=x, transactions=1835")

        #expect(versions == [.accounts: 52, .budgets: 97, .categories: 17, .transactions: 1835])
    }

    @Test("A write names the kinds it bumped")
    func changedHeader() {
        #expect(DataChangeReport.kinds(in: "budgets, transactions, future") == [.budgets, .transactions])
    }

    @Test("A response reads both headers, whatever their case")
    func reportOfAResponse() throws {
        let response = try Self.response(["x-carbure-changes": "budgets=98, transactions=4", "X-Carbure-Changed": "budgets"])

        let report = DataChangeReport(response: response)

        #expect(report == DataChangeReport(versions: [.budgets: 98, .transactions: 4], changed: [.budgets]))
    }

    @Test("An older server sends no version")
    func olderServer() throws {
        #expect(DataChangeReport(response: try Self.response([:])) == nil)
        #expect(DataChangeReport(response: try Self.response([DataChangeReport.versionsHeader: ""])) == nil)
    }

    // MARK: - Versions

    @Test("The first versions are those of the data being loaded")
    func firstVersions() {
        var versions = DataVersions()

        #expect(versions.receive(DataChangeReport(versions: [.budgets: 97, .transactions: 1835])).isEmpty)
        #expect(versions.known == [.budgets: 97, .transactions: 1835])
    }

    @Test("A version that moved is reported, the same one is not")
    func movedVersion() {
        var versions = DataVersions()
        _ = versions.receive(DataChangeReport(versions: [.budgets: 97, .transactions: 1835]))

        #expect(versions.receive(DataChangeReport(versions: [.budgets: 97, .transactions: 1835])).isEmpty)
        #expect(versions.receive(DataChangeReport(versions: [.budgets: 98, .transactions: 1835])) == [.budgets])
        #expect(versions.known[.budgets] == 98)
    }

    @Test("The app's own write, bumped by one, needs no reload")
    func ownWrite() {
        var versions = DataVersions()
        _ = versions.receive(DataChangeReport(versions: [.budgets: 97]))

        #expect(versions.receive(DataChangeReport(versions: [.budgets: 98], changed: [.budgets])).isEmpty)
        #expect(versions.known[.budgets] == 98)
    }

    @Test("A write of someone else in between the app's own is reloaded")
    func writeOfSomeoneElse() {
        var versions = DataVersions()
        _ = versions.receive(DataChangeReport(versions: [.budgets: 97]))

        #expect(versions.receive(DataChangeReport(versions: [.budgets: 99], changed: [.budgets])) == [.budgets])
    }

    @Test("A late response with older versions changes nothing")
    func lateResponse() {
        var versions = DataVersions()
        _ = versions.receive(DataChangeReport(versions: [.budgets: 97]))

        #expect(versions.receive(DataChangeReport(versions: [.budgets: 96])).isEmpty)
        #expect(versions.known[.budgets] == 97)
        versions.reset()
        #expect(versions.known.isEmpty)
    }

    // MARK: - Datasets

    @Test("Each screen reloads when a kind it shows moves")
    func datasetsOfEachKind() {
        #expect(Dataset.affected(by: [.categories]) == [.categories, .budgets, .subBudgets, .transactions, .trends])
        #expect(Dataset.affected(by: [.budgets]) == [.budgets, .subBudgets, .insights, .trends])
        #expect(Dataset.affected(by: [.transactions]) == [.budgets, .subBudgets, .transactions, .insights, .trends])
        #expect(Dataset.affected(by: [.insights]) == [.insights])
        #expect(Dataset.affected(by: [.accounts, .settings, .tags]).isEmpty)
    }
}
