//
//  ProfileViewModelsTests.swift
//  carbureTests
//
//  Created by Claude Code on December 2026.
//

import XCTest
@testable import carbure

/// My profile: the profile, two-factor authentication, the notifications and the devices.
@MainActor
final class ProfileViewModelsTests: XCTestCase {

    // MARK: - Fixtures

    private enum Fixtures {
        static let token = "jwt"
        static let profile = #"{"id":"7","username":"marie","firstname":"Marie","lastname":"Martin","email":"marie@example.org","language":"fr","theme":null}"#
        static let saved = #"{"id":7,"username":"marie","firstname":"Marie","lastname":"Curie","email":"marie@example.org","language":"fr"}"#
        static let savedWithToken = #"{"id":7,"username":"marie","firstname":"Marie","lastname":"Martin","email":"marie@example.org","language":"fr","session":{"token":"new-jwt"}}"#
        static let notifications = """
        {"preferences":{"sync":{"push":true,"email":false},"expense":{"push":"1","email":0},"budget":{"push":true,"email":false},"future":{"push":true,"email":true}},
        "smtp":true,"address":null,"email_available":false,"push_available":true,"budget_threshold":"100","alert_threshold":"150.5",
        "budget_all":true,"budget_thresholds":[{"category":"3","threshold":80}],"budgets":[{"id":3,"name":"Alimentation"},{"id":4,"name":"Logement"}]}
        """
        static let oldNotifications = #"{"preferences":{"sync":{"push":true,"email":false}},"smtp":false,"email_available":false,"push_available":false}"#
        static let mfaOff = #"{"available":true,"required":false,"enabled":false,"recovery_codes_left":0}"#
        static let mfaOn = #"{"available":true,"required":false,"enabled":true,"recovery_codes_left":"10"}"#
        static let codes = #"{"recovery_codes":["aaaaa-bbbbb","ccccc-ddddd"]}"#
        static let devices = """
        [{"id":"1","name":"iPhone17,1","token":"abc","platform":"ios","lastLogin":"2026-12-20 09:21:00","os_version":"26.1","app_version":"1.15.0"},
        {"id":2,"name":"Pixel","token":"","platform":"android"}]
        """
        static let browsers = #"[{"id":5,"label":"Firefox","created_at":"2026-12-01 10:00:00","last_login":"2026-12-20T09:00:00Z"}]"#
        static func error(_ code: String, status: Int = 400, params: String = "{}") -> String {
            #"{"error":"refused","code":\#(status),"error_code":"\#(code)","params":\#(params)}"#
        }
    }

    private let keychain = KeychainService(service: "com.carbure.tests.profile")

    override func tearDown() async throws {
        keychain.deleteCredentials()
        try await super.tearDown()
    }

    /// `key` in the language of the app, as the screens show it.
    private func localized(_ key: String) -> String {
        NSLocalizedString(key, bundle: Bundle(for: ProfileStore.self), comment: "")
    }

    private func network(_ server: StubServer) -> CarbureNetworkService {
        let network = CarbureNetworkService(session: server.session)
        network.setSessionToken(Fixtures.token)
        return network
    }

    private func store(_ server: StubServer, network: CarbureNetworkService? = nil) -> ProfileStore {
        ProfileStore(networkService: network ?? self.network(server), keychain: keychain)
    }

    // MARK: - Profile

    func testProfile_ReadsTheFieldsOfMyProfileAndTheNameShown() throws {
        let profile = try JSONDecoder().decode(UserProfile.self, from: Data(Fixtures.profile.utf8))
        XCTAssertEqual(profile.id, 7)
        XCTAssertEqual(profile.displayName, "Marie Martin")
        XCTAssertEqual(profile.language, "fr")
        var nameless = profile
        nameless.firstname = nil
        nameless.lastname = " "
        XCTAssertEqual(nameless.displayName, "marie")
    }

    func testStore_SavesOnlyInTheBodyAndKeepsTheNewSessionAndBiometricLogin() async throws {
        let server = StubServer()
        server.on("GET", "user/me", json: Fixtures.profile)
        server.on("PUT", "user", json: Fixtures.savedWithToken)
        let network = network(server)
        let sut = store(server, network: network)
        keychain.saveCredentials(username: "marie", password: "old-password", server: "https://carbure.test/api/")

        let saved = try await sut.save(ProfileUpdate(password: "new-password", currentPassword: "old-password"))

        XCTAssertEqual(saved.id, 7)
        XCTAssertEqual(network.currentToken, "new-jwt")
        XCTAssertEqual(keychain.getCredentials()?.password, "new-password")
        let request = try XCTUnwrap(server.requests(to: "user").last)
        XCTAssertEqual(request.query, ["id": "7"])
        XCTAssertEqual(request.jsonBody?["current_password"] as? String, "old-password")
        XCTAssertNil(request.jsonBody?["email"])
        sut.sessionEnded()
        XCTAssertNil(sut.profile)
    }

    func testStore_ReadsTheProfileOnlyWhenNotKnownAndSignedIn() async throws {
        let server = StubServer()
        server.on("GET", "user/me", json: Fixtures.profile)
        let sut = store(server)

        await sut.loadIfNeeded()
        await sut.loadIfNeeded()

        XCTAssertEqual(sut.profile?.displayName, "Marie Martin")
        XCTAssertEqual(server.requests(to: "user/me").count, 1)

        let signedOut = ProfileStore(networkService: CarbureNetworkService(session: server.session), keychain: keychain)
        await signedOut.loadIfNeeded()
        XCTAssertNil(signedOut.profile)
        XCTAssertEqual(server.requests(to: "user/me").count, 1)
    }

    func testStore_LeavesTheBiometricLoginOfAnotherUser() async throws {
        let server = StubServer()
        server.on("PUT", "user", json: Fixtures.savedWithToken)
        let sut = store(server)
        sut.loaded(try JSONDecoder().decode(UserProfile.self, from: Data(Fixtures.profile.utf8)))
        keychain.saveCredentials(username: "paul", password: "paul-password", server: "https://carbure.test/api/")

        _ = try await sut.save(ProfileUpdate(password: "new-password", currentPassword: "old"))

        XCTAssertEqual(keychain.getCredentials()?.password, "paul-password")
    }

    func testAccount_SendsOnlyTheChangedFieldsAndAsksTheCurrentPassword() async {
        let server = StubServer()
        server.on("GET", "user/me", json: Fixtures.profile)
        server.on("PUT", "user", json: Fixtures.saved)
        let sut = AccountViewModel(store: store(server))
        await sut.load()

        XCTAssertFalse(sut.canSave)
        sut.draft.lastname = " Curie "
        XCTAssertEqual(sut.update, ProfileUpdate(lastname: "Curie"))
        XCTAssertFalse(sut.needsCurrentPassword)
        XCTAssertTrue(sut.canSave)

        sut.draft.password = "short"
        XCTAssertTrue(sut.isPasswordTooShort)
        XCTAssertFalse(sut.canSave)
        sut.draft.password = "long-enough"
        XCTAssertTrue(sut.needsCurrentPassword)
        XCTAssertFalse(sut.canSave)
        sut.draft.password = ""

        await sut.save()

        XCTAssertTrue(sut.saved)
        XCTAssertEqual(sut.message, localized("Profile updated"))
        XCTAssertEqual(sut.draft.lastname, "Curie")
        XCTAssertFalse(sut.canSave)
        sut.draft.firstname = "Maria"
        XCTAssertNil(sut.message)
    }

    func testAccount_ShowsTheRefusalOfTheServerInTheLanguageOfTheApp() async {
        let server = StubServer()
        server.on("GET", "user/me", json: Fixtures.profile)
        server.on("PUT", "user", status: 403, json: Fixtures.error("current_password_invalid", status: 403))
        let sut = AccountViewModel(store: store(server))
        await sut.load()
        sut.draft.email = "marie@example.com"
        XCTAssertTrue(sut.needsCurrentPassword)
        sut.draft.currentPassword = "wrong"

        await sut.save()

        XCTAssertFalse(sut.saved)
        XCTAssertEqual(sut.message, localized("The current password is wrong"))
        XCTAssertEqual(sut.draft.email, "marie@example.com")
    }

    func testAccount_UnreadProfileSaysWhy() async {
        let server = StubServer()
        server.goOffline()
        let sut = AccountViewModel(store: store(server))
        await sut.load()

        XCTAssertNotNil(sut.loadError)
        XCTAssertFalse(sut.isLoading)
        XCTAssertEqual(sut.update, ProfileUpdate())
    }

    func testLanguages_AreNamedInTheirOwnLanguage() {
        XCTAssertEqual(AccountDraft.languageName("fr"), "Français")
        XCTAssertEqual(AccountDraft.languageName("de"), "Deutsch")
    }

    func testHub_HidesTheSectionsAnOlderServerDoesNotHave() async {
        let server = StubServer()
        server.on("GET", "user/me", json: Fixtures.profile)
        let sut = ProfileViewModel(networkService: network(server), store: store(server))
        await sut.load()
        XCTAssertEqual(sut.sections, [.account, .devices])

        server.on("GET", "user/mfa", json: Fixtures.mfaOn)
        server.on("GET", "user/notifications", json: Fixtures.notifications)
        await sut.load()
        XCTAssertEqual(sut.sections, ProfileSection.allCases)
        XCTAssertEqual(sut.mfa?.enabled, true)

        server.on("GET", "user/mfa", status: 500, json: "{}")
        await sut.load()
        XCTAssertTrue(sut.hasMfa)
        XCTAssertNil(sut.mfa)
    }

    // MARK: - Two-Factor Authentication

    func testMfa_SetUpGivesTheRecoveryCodesOnce() async throws {
        let server = StubServer()
        server.on("GET", "user/mfa", json: Fixtures.mfaOff)
        server.on("POST", "user/mfa/setup", json: #"{"secret":"ABCDEF","otpauth":"otpauth://totp/Carbure:marie?secret=ABCDEF"}"#)
        server.on("POST", "user/mfa/enable", json: Fixtures.codes)
        let sut = MfaViewModel(networkService: network(server))
        await sut.load()
        XCTAssertEqual(sut.status?.enabled, false)

        await sut.startSetup()
        XCTAssertEqual(sut.setup?.secret, "ABCDEF")
        XCTAssertNotNil(sut.setup?.otpauthURL)
        XCTAssertTrue(sut.isAskingCode)
        XCTAssertFalse(sut.canSubmit)

        server.on("GET", "user/mfa", json: Fixtures.mfaOn)
        sut.code = "123 456"
        await sut.submit()

        XCTAssertEqual(server.requests(to: "user/mfa/enable").last?.jsonBody?["code"] as? String, "123456")
        XCTAssertEqual(sut.recoveryCodes, ["aaaaa-bbbbb", "ccccc-ddddd"])
        XCTAssertEqual(sut.status?.recoveryCodesLeft, 10)
        XCTAssertEqual(sut.message, localized("Two-factor authentication enabled"))
        XCTAssertFalse(sut.isAskingCode)
        sut.codesKept()
        XCTAssertTrue(sut.recoveryCodes.isEmpty)
    }

    func testMfa_AWrongCodeIsSaidAndTheActionStaysAsked() async {
        let server = StubServer()
        server.on("GET", "user/mfa", json: Fixtures.mfaOn)
        server.on("DELETE", "user/mfa", status: 400, json: Fixtures.error("mfa_code_invalid"))
        let sut = MfaViewModel(networkService: network(server))
        await sut.load()

        sut.ask(.disable)
        sut.code = "000000"
        await sut.submit()

        XCTAssertEqual(sut.error, localized("Invalid code. Please try again"))
        XCTAssertEqual(sut.action, .disable)
        sut.code = "aaaaa-bbbbb"
        XCTAssertNil(sut.error)
        sut.cancel()
        XCTAssertFalse(sut.isAskingCode)
    }

    func testMfa_RenewsTheCodesAndDisables() async {
        let server = StubServer()
        server.on("GET", "user/mfa", json: Fixtures.mfaOn)
        server.on("POST", "user/mfa/recovery-codes", json: Fixtures.codes)
        server.on("DELETE", "user/mfa", json: #"{"enabled":false}"#)
        let sut = MfaViewModel(networkService: network(server))

        sut.ask(.renewCodes)
        sut.code = "123456"
        await sut.submit()
        XCTAssertEqual(sut.recoveryCodes.count, 2)
        XCTAssertNil(sut.message)

        server.on("GET", "user/mfa", json: Fixtures.mfaOff)
        sut.ask(.disable)
        sut.code = "aaaaa-bbbbb"
        await sut.submit()
        XCTAssertEqual(server.requests(to: "user/mfa").last { $0.method == "DELETE" }?.jsonBody?["code"] as? String, "aaaaa-bbbbb")
        XCTAssertEqual(sut.status?.enabled, false)
        XCTAssertEqual(sut.message, localized("Two-factor authentication disabled"))
    }

    func testMfa_UnreadStatusSaysWhy() async {
        let server = StubServer()
        server.goOffline()
        let sut = MfaViewModel(networkService: network(server))
        await sut.load()
        XCTAssertNotNil(sut.loadError)
        await sut.submit()
        XCTAssertNil(sut.error)
    }

    // MARK: - Notifications

    func testNotifications_ReadsTheKindsTheAppNamesAndTheThresholds() throws {
        let settings = try JSONDecoder().decode(NotificationSettings.self, from: Data(Fixtures.notifications.utf8))
        XCTAssertEqual(settings.kinds, ["sync", "expense", "budget"])
        XCTAssertEqual(settings.preferences["expense"], NotificationChannels(push: true, email: false))
        XCTAssertEqual(settings.alertThreshold, 150.5)
        XCTAssertTrue(settings.hasCategoryThresholds)
        XCTAssertEqual(settings.budgetName(3), "Alimentation")
        XCTAssertEqual(settings.budgetName(9), "#9")
        XCTAssertEqual(settings.budgetsWithoutThreshold.map(\.id), [4])

        let older = try JSONDecoder().decode(NotificationSettings.self, from: Data(Fixtures.oldNotifications.utf8))
        XCTAssertFalse(older.hasCategoryThresholds)
        XCTAssertEqual(older.budgetThreshold, NotificationSettings.defaultBudgetThreshold)
        XCTAssertNil(older.alertThreshold)
    }

    func testNotifications_AChangeIsShownAtOnceAndUndoneWhenRefused() async {
        let server = StubServer()
        server.on("GET", "user/notifications", json: Fixtures.notifications)
        server.on("PUT", "user/notifications", json: Fixtures.notifications)
        let sut = NotificationsViewModel(networkService: network(server))
        await sut.load()

        await sut.setChannel(kind: "sync", channel: NotificationSettings.email, on: true)
        let body = server.requests(to: "user/notifications").last?.jsonBody
        XCTAssertEqual((body?["preferences"] as? [String: [String: Bool]])?["sync"]?["email"], true)

        server.on("PUT", "user/notifications", status: 400, json: Fixtures.error("budget_alert_threshold_invalid", params: #"{"min":50,"max":200}"#))
        await sut.setBudgetAll(false)
        XCTAssertEqual(sut.settings?.budgetAll, true)
        XCTAssertEqual(sut.error, String(format: localized("The budget alert threshold must be a whole number from %1$d to %2$d (percent)"), 50, 200))

        await sut.setChannel(kind: "budget", channel: NotificationSettings.push, on: false)
        XCTAssertEqual(sut.settings?.preferences["budget"]?.push, true)
    }

    func testNotifications_ThresholdsAreCheckedBeforeBeingSaved() async {
        let server = StubServer()
        server.on("GET", "user/notifications", json: Fixtures.notifications)
        server.on("PUT", "user/notifications", json: Fixtures.notifications)
        let sut = NotificationsViewModel(networkService: network(server))
        await sut.load()

        let refused = await sut.saveThreshold(.budget, text: "300")
        XCTAssertFalse(refused)
        let notAmount = await sut.saveThreshold(.expense, text: "-5")
        XCTAssertFalse(notAmount)
        let noCategory = await sut.saveThreshold(.category(nil), text: "80")
        XCTAssertFalse(noCategory)
        XCTAssertTrue(server.requests(to: "user/notifications").filter { $0.method == "PUT" }.isEmpty)

        let amount = await sut.saveThreshold(.expense, text: "200,5")
        XCTAssertTrue(amount)
        XCTAssertEqual(server.requests(to: "user/notifications").last?.jsonBody?["alertThreshold"] as? String, "200.5")
        let disabled = await sut.saveThreshold(.expense, text: " ")
        XCTAssertTrue(disabled)
        XCTAssertEqual(server.requests(to: "user/notifications").last?.jsonBody?["alertThreshold"] as? String, "")

        let percent = await sut.saveThreshold(.budget, text: "120")
        XCTAssertTrue(percent)
        XCTAssertEqual(server.requests(to: "user/notifications").last?.jsonBody?["budgetThreshold"] as? Int, 120)

        let added = await sut.saveThreshold(.category(4), text: "90")
        XCTAssertTrue(added)
        let thresholds = server.requests(to: "user/notifications").last?.jsonBody?["budgetThresholds"] as? [[String: Int]]
        XCTAssertEqual(thresholds?.count, 2)

        let removed = await sut.saveThreshold(.category(3), text: nil)
        XCTAssertTrue(removed)
        XCTAssertEqual((server.requests(to: "user/notifications").last?.jsonBody?["budgetThresholds"] as? [Any])?.count, 0)
        XCTAssertEqual(ThresholdEdit.category(nil).id, "category-new")
        XCTAssertNotEqual(ThresholdEdit.expense.id, ThresholdEdit.budget.id)
    }

    func testNotifications_UnreadSettingsSayWhy() async {
        let server = StubServer()
        server.goOffline()
        let sut = NotificationsViewModel(networkService: network(server))
        await sut.load()
        XCTAssertNotNil(sut.loadError)
        await sut.setBudgetAll(true)
        XCTAssertNil(sut.settings)
    }

    // MARK: - Devices

    func testDevices_ListsTheAppsAndBrowsersAndKeepsThisDevice() async throws {
        let server = StubServer()
        server.on("GET", "device", json: Fixtures.devices)
        server.on("GET", "user/browser", json: Fixtures.browsers)
        server.on("DELETE", "device", json: "[]")
        server.on("DELETE", "user/browser", json: "[]")
        let sut = DevicesViewModel(networkService: network(server), currentToken: "abc", currentName: "iPhone17,1")
        await sut.load()

        XCTAssertEqual(sut.devices.count, 2)
        XCTAssertTrue(sut.isCurrent(sut.devices[0]))
        XCTAssertFalse(sut.isCurrent(sut.devices[1]))
        XCTAssertNil(sut.devices[1].token)
        XCTAssertEqual(sut.devices[0].system, "iOS 26.1")
        XCTAssertEqual(sut.devices[1].system, "Android")
        XCTAssertNotNil(ServerDate.display(sut.devices[0].lastLogin))
        XCTAssertNotNil(ServerDate.display(sut.browsers?.first?.lastLogin))
        XCTAssertEqual(ServerDate.display("yesterday"), "yesterday")
        XCTAssertNil(ServerDate.display(nil))

        await sut.delete(sut.devices[1])
        XCTAssertEqual(server.requests(to: "device").last?.query, ["id": "2"])
        XCTAssertEqual(sut.devices.count, 1)
        XCTAssertEqual(sut.message, localized("Device deleted"))

        let browser = try XCTUnwrap(sut.browsers?.first)
        await sut.delete(browser)
        XCTAssertEqual(sut.browsers, [])
        XCTAssertEqual(sut.message, localized("Browser removed"))
        XCTAssertFalse(sut.failed)
    }

    func testDevices_WithoutTokenThisDeviceIsFoundByItsName() {
        let sut = DevicesViewModel(networkService: CarbureNetworkService(session: StubServer().session), currentToken: "", currentName: "iPhone17,1")
        XCTAssertTrue(sut.isCurrent(MobileDevice(id: 1, name: "iPhone17,1", platform: "ios")))
        XCTAssertFalse(sut.isCurrent(MobileDevice(id: 2, name: "iPhone17,1", platform: "android")))
    }

    func testDevices_AnOlderServerHasNoBrowsersAndARefusalIsSaid() async {
        let server = StubServer()
        server.on("GET", "device", json: Fixtures.devices)
        server.on("DELETE", "device", status: 404, json: Fixtures.error("device_not_found", status: 404))
        let sut = DevicesViewModel(networkService: network(server), currentToken: "abc", currentName: "x")
        await sut.load()
        XCTAssertNil(sut.browsers)

        await sut.delete(sut.devices[1])
        XCTAssertTrue(sut.failed)
        XCTAssertEqual(sut.message, localized("Device not found"))
        XCTAssertEqual(sut.devices.count, 2)

        server.goOffline()
        await sut.load()
        XCTAssertNotNil(sut.loadError)
    }

    // MARK: - Errors

    func testErrors_GiveTheNumbersOfTheirMessage() {
        let tooShort = ServerError(statusCode: 400, code: "password_too_short", params: ["min": 10])
        XCTAssertEqual(ProfileErrors.message(tooShort), String(format: localized("The password must contain at least %d characters"), 10))
        XCTAssertEqual(ProfileErrors.message(ServerError(statusCode: 409, code: "email_exists")), localized("This email is already used"))
        XCTAssertEqual(ProfileErrors.message(ServerError(statusCode: 500, message: "boom", code: "other")), "boom")
        XCTAssertTrue(ProfileErrors.isMissingRoute(ServerError(statusCode: 404)))
        XCTAssertFalse(ProfileErrors.isMissingRoute(URLError(.notConnectedToInternet)))

        let response = HTTPURLResponse(url: URL(string: "https://carbure.test")!, statusCode: 400, httpVersion: nil, headerFields: nil)
        let body = Data(#"{"error":"x","error_code":"budget_alert_threshold_invalid","params":{"min":"50","max":200,"field":"x"}}"#.utf8)
        XCTAssertEqual(ServerError(response: response, data: body)?.params, ["min": 50, "max": 200])
    }

    func testModels_DecodeTheValuesTheServerSendsAsText() throws {
        let status = try JSONDecoder().decode(MfaStatus.self, from: Data(#"{"available":"1","enabled":"true","recovery_codes_left":"3"}"#.utf8))
        XCTAssertEqual(status, MfaStatus(available: true, enabled: true, recoveryCodesLeft: 3))
        let empty = try JSONDecoder().decode(RecoveryCodes.self, from: Data("{}".utf8))
        XCTAssertTrue(empty.codes.isEmpty)
        let threshold = try JSONDecoder().decode(CategoryThreshold.self, from: Data(#"{"category":"3"}"#.utf8))
        XCTAssertEqual(threshold, CategoryThreshold(category: 3, threshold: 100))
        XCTAssertTrue(ProfileUpdate(email: "a@b.c").changesSomething)
        XCTAssertFalse(ProfileUpdate(currentPassword: "x").changesSomething)
        XCTAssertEqual(WebBrowser(id: 1, label: "Safari").label, "Safari")
        XCTAssertEqual(WatchableBudget(id: 1, name: "Courses").name, "Courses")
    }
}
