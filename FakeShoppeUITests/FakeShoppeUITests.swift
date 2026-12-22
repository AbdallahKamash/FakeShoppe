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

    /// A product opens inside the tab it was picked from, with the tab bar still
    /// showing, and each tab keeps its own history when you switch away and back.
    @MainActor
    func testProductOpensInsideItsTab() throws {
        let app = XCUIApplication.launched(on: "wishlist")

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
        let app = XCUIApplication.launched(on: "shop")

        // The whole card opens the collection, so this taps the photo, well above its label.
        let hero = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Shop the edit'")).firstMatch
        XCTAssertTrue(hero.waitForExistence(timeout: 10), "The big card is not a button")
        hero.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap()
        XCTAssertTrue(app.navigationBars["New In"].waitForExistence(timeout: 5), "The big card's photo did not open New In")
        app.navigationBars.buttons.firstMatch.tap()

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
        let app = XCUIApplication.launched(on: "wishlist")

        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 10), "The tab bar did not appear")
        tabBar.buttons["Search"].tap()

        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "The search field did not appear")
        field.tap()
        field.typeText("Chronograph")

        let watch = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Chronograph Watch'")).firstMatch
        XCTAssertTrue(watch.waitForExistence(timeout: 5), "Typing in the search field found nothing")

        // Words that are really filters are read as such, and the shopper can take them back.
        app.buttons["Clear text"].firstMatch.tap()
        field.typeText("navy hoodie under 60\n")
        XCTAssertTrue(app.text(containing: "Showing Hoodie, Blue").waitForExistence(timeout: 5), "The search was not understood")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Zip Hoodie Navy'")).firstMatch.waitForExistence(timeout: 5))
        app.buttons["Search my exact words"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'No Results'")).firstMatch.waitForExistence(timeout: 5))
    }

    /// Reviews: only some stars, one hidden, and it comes back.
    @MainActor
    func testReviews() throws {
        let app = XCUIApplication.launched(on: "product")
        let menu = app.buttons["Filter and sort reviews"]
        for _ in 0..<8 where !(menu.exists && menu.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(menu.isHittable, "The reviews were not found")
        menu.tap()
        app.buttons["Lowest Rated"].tap()

        let more = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'More about the review by'")).firstMatch
        XCTAssertTrue(app.buttons["More about the review by Maya R."].firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(more.label, "More about the review by Maya R.", "The lowest rating is not first")
        for _ in 0..<4 where !more.isHittable { app.swipeUp(velocity: .slow) }
        more.tap()
        XCTAssertTrue(app.buttons["Report Review"].waitForExistence(timeout: 5), "A review can't be reported")
        app.buttons["Hide Review"].tap()
        let show = app.buttons["Show hidden reviews"]
        XCTAssertTrue(show.waitForExistence(timeout: 5), "The review was not hidden")
        for _ in 0..<4 where !show.isHittable { app.swipeUp(velocity: .slow) }
        show.tap()
        XCTAssertTrue(show.waitForNonExistence(timeout: 5), "The hidden review did not come back")
    }

    /// Search → a product → a size → the bag. Without a size nothing is added.
    @MainActor
    func testSearchToBag() throws {
        let app = XCUIApplication.launched(on: "search")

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
        app.buttons["Size Guide"].tap()
        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 5), "The size guide did not open")
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: 5))
        size.tap()
        add.tap()
        let changed = expectation(for: NSPredicate(format: "value != %@", before ?? ""), evaluatedWith: bag)
        wait(for: [changed], timeout: 5)
    }

    /// Bag → code → Delivery → Payment → Review → placed → the order's own page.
    @MainActor
    func testPurchase() throws {
        let app = XCUIApplication.launched(on: "cart")

        let checkout = CheckoutPage.open(in: app)
        // An empty form says what is missing instead of going on.
        checkout.continueToPayment()
        XCTAssertTrue(app.staticTexts["Enter the city."].waitForExistence(timeout: 5), "Empty fields were accepted")
        checkout.fillInAddress()
        checkout.chooseCountry("Jordan")
        checkout.closeButKeepEditing()
        checkout.continueToPayment()
        checkout.payWithDemoCard()
        checkout.placeOrder()

        let track = app.buttons["Track Order"]
        track.tap()
        XCTAssertTrue(app.buttons["Buy Again"].waitForExistence(timeout: 5), "The order's page did not open")
        XCTAssertEqual(app.tabBars.buttons["Bag"].value as? String ?? "", "", "The bag was not emptied")
    }

    /// A guest can browse, and is asked to sign in only at checkout.
    @MainActor
    func testGuestIsAskedToSignInAtCheckout() throws {
        let app = XCUIApplication.launched(on: "start")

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
        app.buttons["Sign in"].tap()
        XCTAssertTrue(app.textFields["Email"].waitForExistence(timeout: 5), "Sign in did not open")
    }

    /// Account → every row opens a screen → deleting asks for a typed word, then leads to Start.
    @MainActor
    func testAccountAndDeleteAccount() throws {
        let app = XCUIApplication.launched(on: "profile")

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

    /// Start → Sign in: a wrong password is explained and can be corrected; the right one leads to the Shop.
    @MainActor
    func testSignIn() throws {
        let app = XCUIApplication.launched(on: "start")
        let page = SignInPage.open(in: app)
        page.signIn(email: "ada@example.com", password: "Wr0ng!pass")
        XCTAssertTrue(app.text(containing: "That email and password don't match").waitForExistence(timeout: 5), "A wrong password was not explained")

        let password = app.secureTextFields["Password"]
        password.tap()
        password.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + "Str0ng!pass\n")
        // The first sign-in on an account asks what to show; that can be skipped.
        XCTAssertTrue(app.buttons["Skip"].waitForExistence(timeout: 10), "The right password was not accepted")
        page.tapDecliningToSavePassword(app.buttons["Skip"])
        XCTAssertTrue(app.tab("Shop").waitForExistence(timeout: 10), "The right password did not open the Shop")
    }

    /// Search → a heart → Wishlist shows it → a size → it moves to the bag.
    @MainActor
    func testWishlistToBag() throws {
        let app = XCUIApplication.launched(on: "search")
        app.buttons["Watches, 10 items"].press("The Watches category")
        app.buttons["Add Chronograph Watch to Wishlist"].press("The watch's heart")
        XCTAssertTrue(app.buttons["Remove Chronograph Watch from Wishlist"].waitForExistence(timeout: 5), "The heart did not fill")

        app.tab("Wishlist").tap()
        XCTAssertTrue(app.button(startingWith: "Chronograph Watch").waitForExistence(timeout: 5), "The watch is not in the wishlist")
        let bag = app.tab("Bag")
        let before = bag.value as? String ?? ""
        app.buttons["Move Chronograph Watch to Bag"].press("Move to Bag")
        // Products with sizes or colours ask first.
        let confirm = app.buttons["Move to Bag"]
        if confirm.waitForExistence(timeout: 3) {
            for option in ["Silver", "Black", "Gold"] where app.buttons[option].exists && app.buttons[option].isEnabled {
                app.buttons[option].tap()
                break
            }
            confirm.tap()
        }
        wait(for: [expectation(for: NSPredicate(format: "value != %@", before), evaluatedWith: bag)], timeout: 5)
        XCTAssertFalse(app.button(startingWith: "Chronograph Watch").exists, "The watch is still in the wishlist")
    }

    /// An order placed a moment ago is under Account → All Orders, with its steps.
    @MainActor
    func testOrderTracking() throws {
        let app = XCUIApplication.launched(on: "cart")
        let checkout = CheckoutPage.open(in: app)
        checkout.fillInAddress()
        checkout.continueToPayment()
        checkout.payWithDemoCard()
        checkout.placeOrder()
        app.buttons["Keep Shopping"].press("Keep Shopping")

        app.tab("Account").press("The Account tab")
        app.buttons["All Orders"].press("All Orders")
        app.button(startingWith: "Order FS-").press("The new order")
        XCTAssertTrue(app.buttons["Buy Again"].waitForExistence(timeout: 5), "The order's page did not open")
        let steps = app.staticTexts
        XCTAssertEqual(steps.matching(NSPredicate(format: "label BEGINSWITH 'Placed' AND value == 'Done'")).count, 1, "Placed is not done")
        XCTAssertEqual(steps.matching(NSPredicate(format: "label BEGINSWITH 'Shipped' AND value == 'Not yet'")).count, 1, "Shipped is not waiting")
        XCTAssertTrue(app.buttons["Share Receipt"].exists, "The order has no receipt to share")
    }

    /// In Arabic the app is translated and runs from right to left.
    @MainActor
    func testArabicIsMirrored() throws {
        let app = XCUIApplication.launched(on: "shop", arguments: ["-AppleLanguages", "(ar)", "-AppleLocale", "ar_EG"])
        let shop = app.tab("المتجر"), account = app.tab("الحساب")
        XCTAssertTrue(shop.waitForExistence(timeout: 10), "The tabs are not in Arabic")
        XCTAssertGreaterThan(shop.frame.minX, account.frame.minX, "The first tab is not on the right")
        // Not "begins with": the label starts with an invisible right-to-left mark.
        let shirts = app.buttons.matching(NSPredicate(format: "label CONTAINS 'قمصان'")).firstMatch
        XCTAssertTrue(shirts.waitForExistence(timeout: 5), "The categories are not in Arabic")
        account.tap()
        XCTAssertTrue(app.navigationBars["الحساب"].waitForExistence(timeout: 5), "Account is not in Arabic")
    }

    /// Start → Create account → Verify Email → onboarding → Shop.
    @MainActor
    func testSignUpToShop() throws {
        let app = XCUIApplication.launched(on: "start")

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
        // Back keeps what was picked.
        app.navigationBars.buttons["Back"].press("Back on the second step")
        app.buttons["Continue with 1"].press("The pick after going back")

        let notNow = app.buttons["Not now"]
        XCTAssertTrue(notNow.waitForExistence(timeout: 5), "The notifications step did not appear")
        notNow.tap()

        XCTAssertTrue(app.tabBars.buttons["Shop"].waitForExistence(timeout: 10), "The Shop did not appear")
        XCTAssertTrue(app.tabBars.buttons["Shop"].isSelected, "The Shop tab is not selected")
    }

    /// Create account: a used email and a wrong code are explained, and typing it right goes on.
    @MainActor
    func testSignUpProblems() throws {
        let app = XCUIApplication.launched(on: "createAccount")
        app.textFields["Name"].enter("Ada Lovelace")
        let email = app.textFields["Email"]
        email.enter("ada@example.com")
        let password = app.secureTextFields["Password"]
        password.press("The password field")
        dismissStrongPasswordOffer(in: app)
        password.typeText("Str0ng!pass\n")
        XCTAssertTrue(app.text(containing: "This email already has an account").waitForExistence(timeout: 5), "A used email was not explained")

        email.tap()
        email.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 20) + "new@example.com\n")
        password.tap()
        password.typeText("\n")
        let code = app.textFields["Confirmation code, 6 digits"]
        XCTAssertTrue(code.waitForExistence(timeout: 10), "A new email was not accepted")
        code.typeText("000000")
        XCTAssertTrue(app.text(containing: "That code").waitForExistence(timeout: 5), "A wrong code was not explained")
        code.tap()
        code.typeText("123456")
        XCTAssertTrue(app.staticTexts["What are you shopping for?"].waitForExistence(timeout: 10), "The right code was not accepted")
    }

    /// Without a connection the Shop says so, still shows its products and still fills the bag.
    @MainActor
    func testOfflineShopping() throws {
        let app = XCUIApplication.launched(on: "product", arguments: ["-DebugOffline", "YES"])
        XCTAssertTrue(app.descendants(matching: .any)["offlineBanner"].waitForExistence(timeout: 10), "Nothing says the phone is offline")
        let bag = app.tab("Bag")
        let before = bag.value as? String ?? ""
        app.buttons["M"].press("A size")
        app.buttons["Add to Bag"].press("Add to Bag")
        wait(for: [expectation(for: NSPredicate(format: "value != %@", before), evaluatedWith: bag)], timeout: 5)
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

    /// Frames that come late while the Shop scrolls. Only a real iPhone gives numbers that count.
    @MainActor
    func testScrollPerformance() throws {
        let isSimulator = ProcessInfo.processInfo.environment["SIMULATOR_UDID"] != nil
        try XCTSkipIf(isSimulator, "The simulator reports no late frames")
        let app = XCUIApplication.launched(on: "shop")
        XCTAssertTrue(app.tab("Shop").waitForExistence(timeout: 10))
        let options = XCTMeasureOptions()
        options.invocationOptions = [.manuallyStop]
        measure(metrics: [XCTHitchMetric(application: app)], options: options) {
            app.swipeUp(velocity: .fast)
            stopMeasuring()
            app.swipeDown(velocity: .fast)
        }
    }

    /// From a tap on the icon to a Shop that answers to touch, on in-memory services.
    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric(waitUntilResponsive: true)]) {
            _ = XCUIApplication.launched(on: "shop")
        }
    }
}
