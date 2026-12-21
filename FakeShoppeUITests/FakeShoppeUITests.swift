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
        // VoiceOver hears how many items the bag holds, not just "Bag".
        let bagValue = tabBar.buttons["Bag"].value as? String ?? ""
        XCTAssertTrue(bagValue.contains("item"), "The Bag tab has no spoken count: \"\(bagValue)\"")

        // Wishlist → a product.
        let saved = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Black Oversized Tee'")).firstMatch
        XCTAssertTrue(saved.waitForExistence(timeout: 5), "The wishlist is empty")
        saved.tap()
        XCTAssertTrue(app.buttons["Add to Bag"].waitForExistence(timeout: 5), "The product did not open")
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
        XCTAssertFalse(app.buttons["Add to Bag"].exists, "The product is still open")
    }

    /// Shop → a product → back keeps the scroll position; a category and "See all" open grids.
    @MainActor
    func testShopKeepsItsPlaceAndOpensGrids() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-DebugScreen", "shop"]
        app.launch()

        let shoes = app.buttons["Shoes, 15 items"]
        XCTAssertTrue(shoes.waitForExistence(timeout: 10), "The Shop has no categories")
        shoes.tap()
        XCTAssertTrue(app.navigationBars["Shoes"].waitForExistence(timeout: 5), "Shoes did not open its own screen")
        XCTAssertTrue(app.staticTexts["15 items"].waitForExistence(timeout: 5), "The shoes grid has no count")
        app.navigationBars.buttons.firstMatch.tap()

        let seeAll = app.buttons["See all, Trending"]
        for _ in 0..<6 where !(seeAll.exists && seeAll.isHittable) { app.swipeUp() }
        XCTAssertTrue(seeAll.isHittable, "Trending was not reached")
        let before = seeAll.frame.minY
        seeAll.tap()
        XCTAssertTrue(app.navigationBars["Trending"].waitForExistence(timeout: 5), "See all did not open Trending")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(seeAll.waitForExistence(timeout: 5))
        XCTAssertEqual(seeAll.frame.minY, before, accuracy: 30, "Shop lost its place")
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

    /// Search → a product → a size → the bag. Without a size nothing is added.
    @MainActor
    func testSearchToBag() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-DebugScreen", "search"]
        app.launch()

        let popular = app.buttons["Denim"]
        XCTAssertTrue(popular.waitForExistence(timeout: 10), "Search has no popular searches")
        popular.tap()
        let shirt = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Denim Shirt'")).firstMatch
        XCTAssertTrue(shirt.waitForExistence(timeout: 5), "The search found nothing")
        shirt.tap()

        let bag = app.tabBars.buttons["Bag"]
        let add = app.buttons["Add to Bag"]
        XCTAssertTrue(add.waitForExistence(timeout: 5), "The product did not open")
        let before = bag.value as? String
        add.tap()
        XCTAssertEqual(bag.value as? String, before, "It was added without a size")

        let size = app.buttons["M"]
        XCTAssertTrue(size.waitForExistence(timeout: 5) && size.isHittable, "The sizes were not scrolled into view")
        size.tap()
        add.tap()
        let changed = expectation(for: NSPredicate(format: "value != %@", before ?? ""), evaluatedWith: bag)
        wait(for: [changed], timeout: 5)
    }

    /// Bag → code → Delivery → Payment → Review → placed → the order's own page.
    @MainActor
    func testPurchase() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-DebugScreen", "cart"]
        app.launch()

        let checkout = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Checkout'")).firstMatch
        XCTAssertTrue(checkout.waitForExistence(timeout: 10), "The bag has no Checkout button")
        checkout.tap()

        let street = app.textFields["Street and number"]
        XCTAssertTrue(street.waitForExistence(timeout: 5), "Checkout did not open")
        // An empty form says what is missing instead of going on.
        app.buttons["Continue to Payment"].tap()
        XCTAssertTrue(app.staticTexts["Enter the city."].waitForExistence(timeout: 5), "Empty fields were accepted")
        for (field, text) in [("Street and number", "1 Way"), ("City", "London"), ("Postcode", "N1 1AA")] {
            app.textFields[field].tap()
            app.textFields[field].typeText(text)
        }
        app.buttons["Continue to Payment"].tap()

        let demoCard = app.buttons["Fill In the Demo Card"]
        XCTAssertTrue(demoCard.waitForExistence(timeout: 5), "Payment did not open")
        demoCard.tap()
        app.buttons["Review Order"].tap()

        let place = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Place Order'")).firstMatch
        XCTAssertTrue(place.waitForExistence(timeout: 5), "Review did not open")
        place.tap()
        let track = app.buttons["Track Order"]
        XCTAssertTrue(track.waitForExistence(timeout: 10), "The order was not placed")
        track.tap()
        XCTAssertTrue(app.buttons["Buy Again"].waitForExistence(timeout: 5), "The order's page did not open")
        XCTAssertEqual(app.tabBars.buttons["Bag"].value as? String ?? "", "", "The bag was not emptied")
    }

    /// A guest can browse, and is asked to sign in only at checkout.
    @MainActor
    func testGuestIsAskedToSignInAtCheckout() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-DebugScreen", "start"]
        app.launch()

        let guest = app.buttons["Browse as a guest"]
        XCTAssertTrue(guest.waitForExistence(timeout: 10), "Start has no guest option")
        guest.tap()
        let bag = app.tabBars.buttons["Bag"]
        XCTAssertTrue(bag.waitForExistence(timeout: 5), "The shop did not open")
        bag.tap()
        let checkout = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Checkout'")).firstMatch
        XCTAssertTrue(checkout.waitForExistence(timeout: 5), "The guest's bag is empty")
        checkout.tap()
        XCTAssertTrue(app.staticTexts["Sign in to check out"].waitForExistence(timeout: 5), "The guest was not asked to sign in")
        app.buttons["Sign In"].tap()
        XCTAssertTrue(app.textFields["Email"].waitForExistence(timeout: 5), "Sign in did not open")
    }

    /// Account → every row opens a screen → deleting asks for a typed word, then leads to Start.
    @MainActor
    func testAccountAndDeleteAccount() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-DebugScreen", "profile"]
        app.launch()

        XCTAssertTrue(app.navigationBars["Account"].waitForExistence(timeout: 10), "Account did not open")
        for (row, title) in [("Addresses", "Addresses"), ("Notifications", "Notifications"), ("Appearance", "Appearance"),
                             ("Help & About", "Help & About"), ("Privacy & Data", "Privacy & Data")] {
            let button = app.buttons[row]
            for _ in 0..<4 where !button.isHittable { app.swipeUp() }
            button.tap()
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 5), "\(row) did not open")
            if row != "Privacy & Data" { app.navigationBars[title].buttons.firstMatch.tap() }
        }
        app.buttons["Delete Account"].tap()
        let delete = app.buttons["Delete My Account"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        XCTAssertFalse(delete.isEnabled, "The account could be deleted without typing DELETE")
        let field = app.textFields["Type DELETE to confirm"]
        field.tap()
        field.typeText("DELETE")
        delete.tap()
        XCTAssertTrue(app.buttons["Create account"].waitForExistence(timeout: 5), "Deleting did not lead to Start")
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
