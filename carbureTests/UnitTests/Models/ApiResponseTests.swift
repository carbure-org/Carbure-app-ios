//
//  ApiResponseTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 17/10/2026.
//

import XCTest
@testable import carbure

/// Decoding of the answers of the current Carbure API (docs/api.md of the server).
@MainActor
final class ApiResponseTests: XCTestCase {

    // MARK: - Helpers

    private func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try JSONDecoder().decode(type, from: Data(json.utf8))
    }

    // MARK: - Login

    func testLogin_WithSession_ReturnsTheToken() throws {
        let response = try decode(LoginResponse.self, #"{"exp":1762000000,"sub":1,"iat":1759400000,"token":"jwt"}"#)

        XCTAssertEqual(response.result, .session(token: "jwt"))
    }

    func testLogin_WithVerifyChallenge_ReturnsTheChallenge() throws {
        let response = try decode(LoginResponse.self, #"{"mfa":"verify","mfa_token":"challenge","exp":1759400300}"#)

        XCTAssertEqual(response.result, .challenge(MfaChallenge(kind: .verify, token: "challenge", secret: nil, otpauthURL: nil)))
    }

    func testLogin_WithEnrollChallenge_ReturnsTheSecret() throws {
        let json = #"{"mfa":"enroll","mfa_token":"t","exp":1,"secret":"JBSWY3DP","otpauth":"otpauth://totp/Carbure:alice?secret=JBSWY3DP"}"#
        guard case .challenge(let challenge) = try decode(LoginResponse.self, json).result else {
            return XCTFail("A challenge was expected")
        }

        XCTAssertEqual(challenge.kind, .enroll)
        XCTAssertEqual(challenge.secret, "JBSWY3DP")
        XCTAssertEqual(challenge.otpauthURL?.scheme, "otpauth")
    }

    func testLogin_WithAnotherSchemeThanOtpauth_IgnoresTheLink() throws {
        let json = #"{"mfa":"enroll","mfa_token":"t","exp":1,"secret":"JBSWY3DP","otpauth":"https://evil.example.com/"}"#
        guard case .challenge(let challenge) = try decode(LoginResponse.self, json).result else {
            return XCTFail("A challenge was expected")
        }

        XCTAssertNil(challenge.otpauthURL)
        XCTAssertEqual(challenge.secret, "JBSWY3DP")
    }

    func testLoginMfa_WithRecoveryCodes_ReadsThem() throws {
        let response = try decode(LoginResponse.self, #"{"token":"jwt","recovery_codes":["abcde-fghij"]}"#)

        XCTAssertEqual(response.recoveryCodes, ["abcde-fghij"])
    }

    // MARK: - Health

    func testHealth_RequiresUpdate_WhenTheAppIsOlder() throws {
        let health = try decode(ServerHealth.self, #"{"status":"ok","version":"1.5.0","min_mobile_version":"1.2"}"#)

        XCTAssertTrue(health.requiresUpdate(of: "1.1"))
        XCTAssertFalse(health.requiresUpdate(of: "1.2"))
        XCTAssertFalse(health.requiresUpdate(of: "1.10"))
    }

    func testHealth_Currency_OfTheServerOrNone() throws {
        let health = try decode(ServerHealth.self, #"{"status":"ok","version":"1.15.0","currency":"CHF"}"#)
        XCTAssertEqual(health.currency, "CHF")
        XCTAssertNil(try decode(ServerHealth.self, #"{"status":"ok","version":"1.5.0"}"#).currency)
    }

    func testHealth_OfAnOlderServer_NeverRequiresUpdate() throws {
        let health = try decode(ServerHealth.self, #"{"status":"ok"}"#)

        XCTAssertFalse(health.requiresUpdate(of: "0.1"))
    }

    func testHealth_ServerTooOld_ByItsVersionOrWithoutMinimumAppVersion() throws {
        let cases: [(json: String, tooOld: Bool)] = [
            (#"{"version":"1.4.9","min_mobile_version":"1.0"}"#, true),
            (#"{"version":"v1.4.0"}"#, true),
            (#"{"version":"dev"}"#, true),
            (#"{"version":"1.5.0","min_mobile_version":"1.0"}"#, false),
            (#"{"version":"1.13.0-rc1","min_mobile_version":"1.0"}"#, false),
            (#"{"version":"dev","min_mobile_version":"1.0"}"#, false),
        ]
        for testCase in cases {
            let health = try decode(ServerHealth.self, testCase.json)
            XCTAssertEqual(health.isTooOld, testCase.tooOld, testCase.json)
        }
    }

    // MARK: - Data

    func testTransaction_WithNullCardAndNumericLabel_Decodes() throws {
        let json = #"""
        {"id":7,"uuid":"u","imported":"2026-10-01 10:00:00","date":"2026-10-01","rdate":"2026-09-30","type":8,
         "label":12345,"category":0,"amount":-12.5,"card":null,"bank_name":null,"account_number":"00087654321","pointed":0,"user":1}
        """#
        let transaction = try decode(Transaction.self, json)

        XCTAssertEqual(transaction.label, "12345")
        XCTAssertEqual(transaction.card, "")
        XCTAssertEqual(transaction.rdate, "2026-09-30")
    }

    func testCategory_WithNullParent_IsRoot() throws {
        let category = try decode(Category.self, #"{"id":31,"name":"Épargne","parent_category":null,"type":"HORS-BUDGET","icon":"savings","color":"purple"}"#)

        XCTAssertTrue(category.isRoot)
        XCTAssertEqual(category.displayIcon, "banknote.fill")
    }

    func testInsight_WithIcon_Decodes() throws {
        let insight = try decode(Insight.self, #"{"id":1,"name":"Dépenses","color":"red","icon":"trending_down","amount":-1234.5}"#)

        XCTAssertEqual(insight.amount, -1234.5)
        XCTAssertEqual(insight.displayIcon, "chart.line.downtrend.xyaxis")
    }

    func testCategoryIcon_KeepsSymbolsAndMapsMaterialNames() {
        XCTAssertEqual(CategoryIcon.symbolName(for: "cart.fill"), "cart.fill")
        XCTAssertEqual(CategoryIcon.symbolName(for: "local_gas_station"), "fuelpump.fill")
        XCTAssertEqual(CategoryIcon.symbolName(for: "not_an_icon"), CategoryIcon.fallback)
        XCTAssertEqual(CategoryIcon.symbolName(for: nil), CategoryIcon.fallback)
    }

    // MARK: - Test Push

    func testPushOutcome_FromTheResultOfEachDevice() throws {
        let sent = try decode([String: PushDeviceResult].self, #"{"tok":{"success":true,"http_code":200,"status":"sent"}}"#)
        let refused = try decode([String: PushDeviceResult].self, #"{"tok":{"success":false,"status":"error","error":"Push service not configured (push_api_key)"}}"#)

        XCTAssertEqual(SettingViewModel.outcome(of: Array(sent.values)), .success)
        guard case .failure(let message) = SettingViewModel.outcome(of: Array(refused.values)) else {
            return XCTFail("A failure was expected")
        }
        XCTAssertTrue(message.contains("push_api_key"))
        guard case .failure = SettingViewModel.outcome(of: []) else {
            return XCTFail("No device is a failure")
        }
    }
}
