//
//  Pages.swift
//  FakeShoppeTests
//

import XCTest

// Page objects: what a person can do on a screen, in one place, so a changed label is fixed once.
// Every action waits for its result; a failure names the screen it happened on.

@MainActor
extension XCUIApplication {
    /// Opens `screen` on in-memory services: no network, no real account, nothing left behind.
    static func launched(on screen: String, arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-DebugScreen", screen] + arguments
        app.launch()
        return app
    }

    func tab(_ name: String) -> XCUIElement { tabBars.buttons[name] }

    func button(startingWith label: String) -> XCUIElement {
        buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
    }

    func text(containing words: String) -> XCUIElement {
        staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
    }
}

@MainActor
extension XCUIElement {
    /// Waits for the element, then taps it.
    func press(_ what: String, timeout: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(waitForExistence(timeout: timeout), "\(what) is missing", file: file, line: line)
        tap()
    }

    func enter(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        press("The field \(self)", file: file, line: line)
        typeText(text)
    }
}

@MainActor
struct SignInPage {
    let app: XCUIApplication

    /// From Start.
    static func open(in app: XCUIApplication) -> SignInPage {
        app.buttons["I have an account"].press("Start's sign-in button")
        XCTAssertTrue(app.textFields["Email"].waitForExistence(timeout: 5), "Sign in did not open")
        return SignInPage(app: app)
    }

    func signIn(email: String, password: String) {
        app.textFields["Email"].enter(email)
        app.secureTextFields["Password"].enter(password + "\n")
    }

    /// iOS offers to save a password that worked. The offer belongs to the system, not to the app.
    func declineSavingPassword(untilHittable button: XCUIElement) {
        let owners = [app, XCUIApplication(bundleIdentifier: "com.apple.springboard")]
        // The dialog comes when it likes, and a tap while it slides in is lost: keep looking.
        for _ in 0..<15 {
            if let notNow = owners.map({ $0.buttons["Not Now"] }).first(where: { $0.exists }) {
                notNow.tap()
                _ = notNow.waitForNonExistence(timeout: 2)
            } else if button.isHittable, !button.waitForNonExistence(timeout: 1), !owners.contains(where: { $0.buttons["Not Now"].exists }) {
                return
            }
        }
    }
}

@MainActor
struct CheckoutPage {
    let app: XCUIApplication

    static func open(in app: XCUIApplication) -> CheckoutPage {
        app.button(startingWith: "Checkout").press("The bag's Checkout button")
        XCTAssertTrue(app.textFields["Street and number"].waitForExistence(timeout: 5), "Checkout did not open")
        return CheckoutPage(app: app)
    }

    func continueToPayment() { app.buttons["Continue to Payment"].press("Continue to Payment") }

    func fillInAddress() {
        for (field, text) in [("Street and number", "1 Way"), ("City", "London"), ("Postcode", "N1 1AA")] {
            app.textFields[field].enter(text)
        }
    }

    func payWithDemoCard() {
        app.buttons["Fill In the Demo Card"].press("Payment's demo card")
        app.buttons["Review Order"].press("Review Order")
    }

    func placeOrder() {
        app.button(startingWith: "Place Order").press("Place Order")
        XCTAssertTrue(app.buttons["Track Order"].waitForExistence(timeout: 10), "The order was not placed")
    }
}
