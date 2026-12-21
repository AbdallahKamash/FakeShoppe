//
//  FakeShoppeUITests.swift
//  FakeShoppeUITests
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import XCTest

/// Walks the app from the outside. Every test launches with `-DebugScreen start`,
/// which runs the app on its in-memory services: no network, no real account,
/// and nothing left behind on the device.
final class FakeShoppeUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launchOnStart() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-DebugScreen", "start"]
        app.launch()
        return app
    }

    /// Start → Sign in.
    @MainActor
    func testStartToSignIn() throws {
        let app = launchOnStart()

        let haveAccount = app.buttons["I have an account"]
        XCTAssertTrue(haveAccount.waitForExistence(timeout: 10), "Start did not appear")
        haveAccount.tap()

        XCTAssertTrue(app.textFields["Email"].waitForExistence(timeout: 5), "Sign in did not appear")
        XCTAssertTrue(app.secureTextFields["Password"].exists, "The password field is missing")
    }

    /// Start → Create account → Verify Email → onboarding → Shop.
    @MainActor
    func testSignUpToShop() throws {
        let app = launchOnStart()

        let createAccount = app.buttons["Create account"]
        XCTAssertTrue(createAccount.waitForExistence(timeout: 10), "Start did not appear")
        createAccount.tap()

        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5), "Create account did not appear")
        name.tap()
        name.typeText("Grace Hopper")

        let email = app.textFields["Email"]
        email.tap()
        email.typeText("grace@example.com")

        let password = app.secureTextFields["Password"]
        password.tap()
        dismissStrongPasswordOffer(in: app)
        password.typeText("Str0ng!pass")

        // The keyboard can cover the button; Return on the last field submits the form.
        app.typeText("\n")

        // The fake service accepts one code. The Demo build needs no confirmation
        // and skips this screen.
        let code = app.textFields["Confirmation code, 6 digits"]
        if code.waitForExistence(timeout: 5) {
            code.typeText("123456")
        }

        let categories = app.staticTexts["What are you shopping for?"]
        XCTAssertTrue(categories.waitForExistence(timeout: 10), "Onboarding did not appear")
        app.buttons["Watches"].tap()
        app.buttons["Continue with 1"].tap()

        let notNow = app.buttons["Not now"]
        XCTAssertTrue(notNow.waitForExistence(timeout: 5), "The notifications step did not appear")
        notNow.tap()

        XCTAssertTrue(app.tabBars.buttons["Shop"].waitForExistence(timeout: 10), "The Shop did not appear")
        XCTAssertTrue(app.tabBars.buttons["Shop"].isSelected, "The Shop tab is not selected")
    }

    /// iOS may offer its own strong password over a new-password field. Choose to type our own.
    @MainActor
    private func dismissStrongPasswordOffer(in app: XCUIApplication) {
        for label in ["Choose My Own Password", "Other Options…", "Close", "Not Now"] {
            let button = app.buttons[label]
            if button.waitForExistence(timeout: 1) {
                button.tap()
                return
            }
        }
    }

    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
