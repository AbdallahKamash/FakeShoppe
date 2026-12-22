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

    /// Taps a button after signing in. iOS offers to save the password whenever it likes, even
    /// between a look and a tap, so this declines the offer until the button has worked.
    func tapDecliningToSavePassword(_ button: XCUIElement) {
        let owners = [app, XCUIApplication(bundleIdentifier: "com.apple.springboard")]
        for _ in 0..<15 {
            if let notNow = owners.map({ $0.buttons["Not Now"] }).first(where: { $0.exists }) {
                notNow.tap()
                _ = notNow.waitForNonExistence(timeout: 2)
            } else if button.exists, button.isHittable {
                button.tap()
                if button.waitForNonExistence(timeout: 2) { return }
            } else if !button.waitForExistence(timeout: 1) {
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

    /// The list opens over the form, and can be searched.
    func chooseCountry(_ name: String) {
        app.button(startingWith: "Country or region").press("The country")
        app.searchFields.firstMatch.enter(name)
        app.buttons.matching(NSPredicate(format: "label == %@", name)).firstMatch.press(name)
        XCTAssertTrue(app.buttons["Continue to Payment"].waitForExistence(timeout: 5), "Choosing a country did not lead back")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label == 'Country or region' AND value == %@", name)).firstMatch.waitForExistence(timeout: 5), "The country was not taken")
    }

    /// Closing asks before it throws away a typed address.
    func closeButKeepEditing() {
        app.buttons["Close"].firstMatch.press("Close")
        XCTAssertTrue(app.buttons["Discard"].waitForExistence(timeout: 5), "A typed address was thrown away without asking")
        let keep = app.buttons["Keep Editing"]
        if keep.exists { keep.tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
        XCTAssertTrue(app.buttons["Discard"].waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.textFields["City"].value as? String, "London", "The address was lost")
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
