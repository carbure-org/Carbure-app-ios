//
//  FirstLaunchViewModelTests.swift
//  carbureTests
//
//  Created by Claude Code on December 2026.
//

import Foundation
import Testing
@testable import carbure

@MainActor
@Suite("First launch")
struct FirstLaunchViewModelTests {

    private enum Fixtures {
        static let server = "https://carbure.example/api/"
        static let suiteName = "com.carbure.tests.firstlaunch"
        static let webPage = "<html></html>"
    }

    private let server = StubServer()

    private func makeSUT() -> FirstLaunchViewModel {
        FirstLaunchViewModel(networkService: CarbureNetworkService(session: server.session), resultDisplay: .zero)
    }

    @Test("A server that works is given to be saved")
    func workingServer() async {
        server.on("GET", ApiFixtures.Path.health, json: ApiFixtures.health)
        let sut = makeSUT()
        #expect(!sut.canTest)

        sut.serverURL = " \(Fixtures.server) "
        let saved = await sut.testServer()

        #expect(saved == Fixtures.server)
        #expect(sut.serverCheck == .reachable(version: "1.13.0"))
        #expect(!sut.canTest)
        sut.serverURL = "https://other.example/api/"
        #expect(sut.serverCheck == .idle)
    }

    @Test("A server that fails is not saved and can be tested again")
    func failingServer() async {
        server.goOffline()
        let sut = makeSUT()
        sut.serverURL = Fixtures.server

        let saved = await sut.testServer()

        #expect(saved == nil)
        #expect(sut.serverCheck == .unreachable)
        #expect(sut.canTest)
    }

    @Test("An invalid address is not tested")
    func invalidAddress() async {
        let sut = makeSUT()
        sut.serverURL = "carbure.example"

        #expect(await sut.testServer() == nil)
        #expect(server.requests().isEmpty)
    }

    @Test("The first launch lasts until a server is saved")
    func serverConfigured() throws {
        let defaults = try #require(UserDefaults(suiteName: Fixtures.suiteName))
        defaults.removePersistentDomain(forName: Fixtures.suiteName)
        defer { defaults.removePersistentDomain(forName: Fixtures.suiteName) }
        let login = LoginViewModel(defaults: defaults, networkService: CarbureNetworkService(session: server.session))
        #expect(!login.isServerConfigured)

        login.changeServer(to: Fixtures.server)

        #expect(login.isServerConfigured)
        #expect(LoginViewModel(defaults: defaults).isServerConfigured)
    }

    // MARK: - Server Check

    @Test("The test tells why a server cannot be used", arguments: [
        (200, #"{"version":"1.4.0"}"#, ServerCheck.serverTooOld),
        (200, #"{"version":"dev"}"#, .serverTooOld),
        (200, #"{"version":"dev","min_mobile_version":"1.0"}"#, .reachable(version: "dev")),
        (200, #"{"version":"3.0.0","min_mobile_version":"99.0"}"#, .updateRequired),
        (200, #"{"hello":"world"}"#, .notCarbure),
        (200, Fixtures.webPage, .notCarbure),
        (404, Fixtures.webPage, .notCarbure),
        (500, "{}", .serverError)
    ])
    func outcomes(status: Int, body: String, expected: ServerCheck) async {
        server.on("GET", ApiFixtures.Path.health, status: status, json: body)

        let result = await CarbureNetworkService(session: server.session).checkServer(Fixtures.server)

        #expect(result == expected)
    }

    @Test("A refused certificate is told apart from a server that does not answer")
    func certificate() {
        #expect(ServerCheck(failure: URLError(.serverCertificateHasBadDate)) == .invalidCertificate)
        #expect(ServerCheck(failure: URLError(.serverCertificateUntrusted)) == .invalidCertificate)
        #expect(ServerCheck(failure: URLError(.timedOut)) == .unreachable)
    }

    @Test("Only an http address is not secured", arguments: [
        ("http://192.168.1.2/api/", true),
        (" HTTP://carbure.example", true),
        ("https://carbure.example/api/", false),
        ("http", false),
        ("", false)
    ])
    func insecure(url: String, expected: Bool) {
        #expect(ServerConfiguration.isInsecure(url) == expected)
    }

    @Test("The settings test the typed server until it changes")
    func settings() async {
        server.on("GET", ApiFixtures.Path.health, json: ApiFixtures.health)
        let sut = SettingViewModel(networkService: CarbureNetworkService(session: server.session))

        await sut.testServer("not a url")
        #expect(sut.serverCheck == .idle)
        await sut.testServer(Fixtures.server)
        #expect(sut.serverCheck == .reachable(version: "1.13.0"))
        sut.clearServerCheck()
        #expect(sut.serverCheck == .idle)
    }
}
