//
//  E2EApp.swift
//  carbureUITests
//
//  Created by Claude Code on December 2026.
//

import XCTest

/// The app launched against the test server of `e2e/run.sh`, in English, on the server's
/// data set (`tests/e2e/server/seed.php` of the server repository), recreated before
/// each test.
///
/// The server URL comes from `CARBURE_E2E_SERVER` (`TEST_RUNNER_CARBURE_E2E_SERVER` for
/// `xcodebuild`); without it the tests are skipped, so ⌘U and the CI run only the unit tests.
@MainActor
struct E2EApp {

    // MARK: - Types

    /// Users of the server's data set (password: `<username>-password`).
    enum User: String {
        case admin
        case marie

        var password: String { rawValue + "-password" }
    }

    // MARK: - Constants

    private enum Constants {
        static let environmentKey = "CARBURE_E2E_SERVER"
        static let resetPath = "__e2e/reset"
        static let timeout: TimeInterval = 15
        static let springboard = "com.apple.springboard"
        /// Buttons of the system alerts the app may raise (notifications, passwords).
        static let systemAlertButtons = ["Allow", "Not Now", "Don’t Allow", "Don't Allow"]
    }

    /// Labels of the app in English.
    enum Label {
        static let username = "Enter your username"
        static let password = "Enter your password"
        static let signIn = "Sign In"
        static let budgetTab = "Budget"
        static let insightsTab = "Insights"
        static let menu = "Menu"
        static let previousMonth = "Previous month"
        static let point = "Point"
        static let categorize = "Categorize"
        static let pointedFilter = "Filter pointed transactions"
        static let transactionList = "Transaction list"
        static let trend = "Trend"
        static let settings = "Settings"
        static let logout = "Logout"
        static let confirmLogout = "Log out"
        static let close = "Close"

        static func transactionsTab(_ count: Int) -> String { "\(count) Transactions" }
        static func openDetails(_ label: String) -> String { "Open details for \(label)" }
    }

    // MARK: - Properties

    let app = XCUIApplication()

    // MARK: - Setup

    /// Base URL of the test server, or a skip of the test.
    static func serverURL() throws -> String {
        guard let url = ProcessInfo.processInfo.environment[Constants.environmentKey], !url.isEmpty else {
            throw XCTSkip("Set CARBURE_E2E_SERVER, see e2e/README.md")
        }
        return url.hasSuffix("/") ? url : url + "/"
    }

    /// Recreate the data set, then launch the app on the login screen of the test server.
    static func launch() async throws -> E2EApp {
        let server = try serverURL()
        try await reset(server)
        let sut = E2EApp()
        sut.app.launchArguments = [
            "-AppleLanguages", "(en)",
            "-AppleLocale", "en_US",
            // UserDefaults of this launch only: the server, no saved username, no Face ID
            "-serverURL", server,
            "-savedUsername", "",
            "-biometricAuthEnabled", "NO"
        ]
        sut.app.launch()
        return sut
    }

    private static func reset(_ server: String) async throws {
        let url = try XCTUnwrap(URL(string: server + Constants.resetPath))
        let (_, response) = try await URLSession.shared.data(from: url)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        XCTAssertTrue((200..<300).contains(status), "Reset of the data set: HTTP \(status)")
    }

    // MARK: - Actions

    /// Sign in with the form; the main screen shows the month afterwards.
    func signIn(_ user: User = .marie) {
        dismissSystemAlerts()
        let username = app.textFields[Label.username]
        XCTAssertTrue(username.waitForExistence(timeout: Constants.timeout), "No login form")
        username.tap()
        username.typeText(user.rawValue)
        let password = app.secureTextFields[Label.password]
        password.tap()
        password.typeText(user.password)
        app.buttons[Label.signIn].tap()
        dismissSystemAlerts()
    }

    /// Accept or dismiss the alerts of the system (notifications permission, passwords).
    func dismissSystemAlerts() {
        let springboard = XCUIApplication(bundleIdentifier: Constants.springboard)
        for label in Constants.systemAlertButtons {
            let button = springboard.alerts.buttons[label]
            if button.waitForExistence(timeout: 1) { button.tap() }
        }
    }

    /// Wait for `element`, failing the test with `message` when it does not appear.
    @discardableResult
    func expect(_ element: XCUIElement, _ message: String) -> XCUIElement {
        XCTAssertTrue(element.waitForExistence(timeout: Constants.timeout), message)
        return element
    }

    /// An element of the screen whose label contains `text`.
    func element(containing text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// Pull the list down, as to refresh it.
    func pullToRefresh(_ element: XCUIElement) {
        let start = element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15))
        let end = element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
        start.press(forDuration: 0.1, thenDragTo: end)
    }
}

// MARK: - Element

extension XCUIElement {
    /// Wait until the element can be tapped, e.g. once a navigation animation ended.
    func waitForHittable(timeout: TimeInterval = 5) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: self)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}
