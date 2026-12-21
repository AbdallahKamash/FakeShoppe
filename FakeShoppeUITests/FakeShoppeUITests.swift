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

    /// A product opens inside the tab it was picked from, with the tab bar still
    /// showing, and each tab keeps its own history when you switch away and back.
    @MainActor
    func testProductOpensInsideItsTab() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-DebugScreen", "wishlist"]
        app.launch()

        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 10), "The tab bar did not appear")
        // VoiceOver hears how many items the cart holds, not just "Cart".
        let cartValue = tabBar.buttons["Cart"].value as? String ?? ""
        XCTAssertTrue(cartValue.contains("item"), "The Cart tab has no spoken count: \"\(cartValue)\"")

        // Wishlist → a product.
        let saved = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Black Oversized Tee'")).firstMatch
        XCTAssertTrue(saved.waitForExistence(timeout: 5), "The wishlist is empty")
        saved.tap()
        XCTAssertTrue(app.buttons["Add to Cart"].waitForExistence(timeout: 5), "The product did not open")
        XCTAssertTrue(tabBar.isHittable, "The tab bar is hidden on a product opened from Wishlist")

        // Search → a product. Browsing a category rather than typing keeps the search
        // field inactive, so the tab bar stays as it is; typing is covered by
        // testSearchFieldFindsAProduct.
        tabBar.buttons["Search"].tap()
        let watches = app.buttons["Watches, 10 items"]
        XCTAssertTrue(watches.waitForExistence(timeout: 5), "Search did not show its categories")
        watches.tap()
        let watch = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Chronograph Watch'")).firstMatch
        XCTAssertTrue(watch.waitForExistence(timeout: 5), "Search showed no watches")
        watch.tap()
        XCTAssertTrue(app.staticTexts["Chronograph Watch"].waitForExistence(timeout: 5), "The watch did not open")
        XCTAssertTrue(tabBar.isHittable, "The tab bar is hidden on a product opened from Search")

        // Wishlist still shows its product; tapping the open tab goes back to the list.
        tabBar.buttons["Wishlist"].tap()
        XCTAssertTrue(app.staticTexts["Black Oversized Tee"].waitForExistence(timeout: 5), "Wishlist lost its history")
        tabBar.buttons["Wishlist"].tap()
        XCTAssertTrue(saved.waitForExistence(timeout: 5), "Tapping the open tab did not go back to the list")
        XCTAssertFalse(app.buttons["Add to Cart"].exists, "The product is still open")
    }

    /// The Search tab uses the system search field: typing in it lists matching products.
    @MainActor
    func testSearchFieldFindsAProduct() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-DebugScreen", "wishlist"]
        app.launch()

        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 10), "The tab bar did not appear")
        tabBar.buttons["Search"].tap()

        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "The search field did not appear")
        field.tap()
        field.typeText("Chronograph")

        let watch = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Chronograph Watch'")).firstMatch
        XCTAssertTrue(watch.waitForExistence(timeout: 5), "Typing in the search field found nothing")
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
