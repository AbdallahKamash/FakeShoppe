//
//  FakeShoppeUITests.swift
//  FakeShoppeUITests
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import XCTest

final class FakeShoppeUITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    /// Start → Login. Needs no account or network: a fresh install with no
    /// stored session lands on Start.
    @MainActor
    func testStartToLogin() throws {
        let app = XCUIApplication()
        app.launch()

        let haveAccount = app.buttons["I already have an account"]
        XCTAssertTrue(haveAccount.waitForExistence(timeout: 10), "Start screen did not appear")
        haveAccount.tap()

        XCTAssertTrue(app.staticTexts["Login"].waitForExistence(timeout: 5), "Login screen did not appear")
        XCTAssertTrue(app.textFields["Email"].exists, "Email field is missing")
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
