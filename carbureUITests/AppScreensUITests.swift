//
//  AppScreensUITests.swift
//  carbureUITests
//
//  Created by Claude Code on December 2026.
//

import XCTest

/// The screens of the app driven like a user, against a real Carbure server: run with
/// `e2e/run.sh`, skipped otherwise (see `E2EApp`).
@MainActor
final class AppScreensUITests: XCTestCase {

    private typealias Label = E2EApp.Label

    /// The server's data set (`tests/e2e/server/seed.php`).
    private enum DataSet {
        static let transactionsThisMonth = 6
        static let transactionsLastMonth = 3
        static let unpointed = "CB SUPERMARCHE CASINO"
        static let uncategorized = "CB BOULANGERIE PAUL"
        static let lastMonthOnly = "CB SUPERMARCHE CARREFOUR"
        static let parentCategory = "Alimentation"
        static let category = "Supermarché"
        static let housing = "Logement"
        static let insight = "Dépenses"
    }

    override func setUp() async throws {
        continueAfterFailure = false
    }

    // MARK: - Login

    func testSignIn_ShowsTheMonthOnEveryTab() async throws {
        let sut = try await E2EApp.launch()

        sut.signIn()

        sut.expect(sut.app.buttons[Label.transactionsTab(DataSet.transactionsThisMonth)], "No transactions of the month")
        sut.expect(sut.app.buttons[Label.openDetails(DataSet.unpointed)], "No transaction of the data set")
        sut.app.buttons[Label.budgetTab].tap()
        sut.expect(sut.element(containing: DataSet.housing), "No budget of the data set")
        sut.app.buttons[Label.insightsTab].tap()
        sut.expect(sut.element(containing: DataSet.insight), "No insight of the data set")
    }

    func testSignIn_WithAWrongPasswordShowsTheError() async throws {
        let sut = try await E2EApp.launch()
        sut.dismissSystemAlerts()
        let username = sut.expect(sut.app.textFields[Label.username], "No login form")
        username.tap()
        username.typeText(E2EApp.User.marie.rawValue)
        sut.app.secureTextFields[Label.password].tap()
        sut.app.secureTextFields[Label.password].typeText("wrong")

        sut.app.buttons[Label.signIn].tap()

        sut.expect(sut.app.alerts.firstMatch, "No error shown")
        XCTAssertFalse(sut.app.buttons[Label.transactionsTab(DataSet.transactionsThisMonth)].exists)
    }

    // MARK: - Transactions

    func testPoint_TheTransactionLeavesTheListOfThoseToCheck() async throws {
        let sut = try await E2EApp.launch()
        sut.signIn()
        let row = sut.expect(sut.app.buttons[Label.openDetails(DataSet.unpointed)], "No transaction to point")

        row.tap()
        sut.expect(sut.app.buttons[Label.point], "No Point button").tap()

        // Back on the list, reloaded from the server, then only the transactions to check
        let list = sut.expect(sut.app.descendants(matching: .any)[Label.transactionList], "No list")
        sut.pullToRefresh(list)
        sut.app.switches[Label.pointedFilter].tap()
        XCTAssertTrue(sut.app.buttons[Label.openDetails(DataSet.uncategorized)].waitForExistence(timeout: 5))
        XCTAssertFalse(sut.app.buttons[Label.openDetails(DataSet.unpointed)].exists, "Still to check after pointing")
    }

    func testCategorize_TheTransactionGetsItsCategory() async throws {
        let sut = try await E2EApp.launch()
        sut.signIn()
        sut.expect(sut.app.buttons[Label.openDetails(DataSet.uncategorized)], "No uncategorized transaction").tap()

        sut.expect(sut.app.buttons[Label.categorize], "No Categorize button").tap()
        sut.expect(sut.app.buttons[DataSet.parentCategory], "No parent category").tap()
        sut.expect(sut.app.navigationBars[DataSet.parentCategory], "The sub-categories are not shown")
        let subCategory = sut.expect(sut.app.buttons[DataSet.category], "No sub-category")
        XCTAssertTrue(subCategory.waitForHittable(), "The sub-category cannot be tapped")
        // Only a category without sub-categories can be picked (Carbure#609)
        XCTAssertFalse(sut.app.collectionViews.buttons[DataSet.parentCategory].exists, "The parent category can be picked")
        subCategory.tap()

        // Saved, the detail closes: opened again, it shows the new category
        sut.expect(sut.app.buttons[Label.openDetails(DataSet.uncategorized)], "Not back on the list").tap()
        sut.expect(sut.element(containing: "Category: \(DataSet.category)"), "The new category is not shown")
    }

    // MARK: - Months

    func testPreviousMonth_ShowsItsTransactions() async throws {
        let sut = try await E2EApp.launch()
        sut.signIn()
        sut.expect(sut.app.buttons[Label.transactionsTab(DataSet.transactionsThisMonth)], "No month loaded")

        sut.app.buttons[Label.previousMonth].tap()

        sut.expect(sut.app.buttons[Label.transactionsTab(DataSet.transactionsLastMonth)], "The previous month is not shown")
        sut.expect(sut.app.buttons[Label.openDetails(DataSet.lastMonthOnly)], "No transaction of the previous month")
    }

    // MARK: - Menu

    func testMenu_TrendSettingsAndLogout() async throws {
        let sut = try await E2EApp.launch()
        sut.signIn()
        sut.expect(sut.app.buttons[Label.menu], "No menu").tap()

        sut.expect(sut.app.buttons[Label.trend], "No Trend in the menu").tap()
        sut.expect(sut.element(containing: "Last 24 months"), "The trend is not shown")
        sut.app.navigationBars.buttons.firstMatch.tap()

        sut.expect(sut.app.buttons[Label.settings], "No Settings in the menu").tap()
        sut.expect(sut.app.navigationBars[Label.settings], "The settings are not shown")
        sut.app.navigationBars.buttons.firstMatch.tap()

        sut.expect(sut.app.buttons[Label.logout], "No Logout in the menu").tap()
        sut.expect(sut.app.buttons[Label.confirmLogout], "No logout confirmation").tap()
        sut.expect(sut.app.buttons[Label.signIn], "Not back on the login screen")
    }
}
