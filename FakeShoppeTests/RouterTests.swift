//
//  RouterTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Router")
struct RouterTests {
    private func signedIn() -> Router {
        let router = Router()
        router.replaceWith(.homepage)
        return router
    }

    // MARK: Sign-in area

    // Regression test for audit 1.4: removeLast() on an empty path crashed.
    @Test func popOnEmptyPathDoesNothing() {
        let router = Router()
        router.pop()
        #expect(router.authPath.isEmpty)
        #expect(router.root == .start)
        let home = signedIn()
        home.pop()
        #expect(home.tabPaths == TabPaths())
    }

    @Test func pushThenPop() {
        let router = Router()
        router.push(.signIn)
        router.push(.forgotPassword(email: "ada@example.com"))
        #expect(router.authPath == [.signIn, .forgotPassword(email: "ada@example.com")])
        router.pop()
        #expect(router.authPath == [.signIn])
    }

    @Test func whenReadyWaitsForMarkReady() {
        let router = Router()
        var ran = 0
        router.whenReady { ran += 1 }
        #expect(ran == 0)
        router.markReady()
        #expect(ran == 1)
        router.whenReady { ran += 1 }   // after ready: runs immediately
        #expect(ran == 2)
        router.markReady()              // a second markReady doesn't rerun actions
        #expect(ran == 2)
    }

    @Test func showOnTopOfRootDoesNotStack() {
        let router = Router()
        router.push(.signIn)
        router.showOnTopOfRoot(.resetPassword)
        router.showOnTopOfRoot(.resetPassword)
        #expect(router.authPath == [.resetPassword])
    }

    @Test("Showing a screen on top of the root happens at once, with no delay")
    func showOnTopOfRootIsImmediate() {
        let router = Router()
        router.push(.createAccount)
        router.showOnTopOfRoot(.verifyEmail)
        #expect(router.authPath == [.verifyEmail])
    }

    @Test("A recovery link while signed in leaves the tabs for Reset Password")
    func recoveryWhileSignedIn() {
        let router = signedIn()
        router.push(.product(id: "item4"))
        router.showOnTopOfRoot(.resetPassword)
        #expect(router.root == .start)
        #expect(router.authPath == [.resetPassword])
    }

    // MARK: Tabs

    @Test("Going to the homepage opens it on Shop with no history in any tab")
    func homepageOpensOnShop() {
        let router = signedIn()
        router.selectedTab = .wishlist
        router.push(.product(id: "item4"))
        router.push(.signIn)
        router.replaceWith(.homepage)
        #expect(router.selectedTab == .shop)
        #expect(router.tabPaths == TabPaths())
        #expect(router.authPath.isEmpty)
    }

    @Test("Signing out clears every tab and the search, so the next account starts fresh")
    func signOutClearsTabs() {
        let router = signedIn()
        router.push(.product(id: "item4"))
        router.search(for: "Watches")
        router.replaceWith(.start)
        #expect(router.root == .start)
        #expect(router.tabPaths == TabPaths())
        #expect(router.searchQuery.isEmpty)
    }

    @Test("A product opens on the selected tab, and switching tabs keeps each tab's history")
    func tabsKeepTheirHistory() {
        let router = signedIn()
        router.select(.search)
        router.push(.product(id: "item4"))
        router.select(.wishlist)
        router.push(.product(id: "item7"))
        router.select(.shop)
        #expect(router.tabPaths.search == [.product(id: "item4")])
        #expect(router.tabPaths.wishlist == [.product(id: "item7")])
        #expect(router.tabPaths.shop.isEmpty)
        router.select(.search)
        router.pop()
        #expect(router.tabPaths.search.isEmpty)
        #expect(router.tabPaths.wishlist == [.product(id: "item7")])
    }

    @Test("A button that sends you to a tab (Go to Cart, Start shopping) opens its first screen")
    func showTabOpensFirstScreen() {
        let router = signedIn()
        router.select(.cart)
        router.push(.product(id: "item4"))
        router.select(.shop)
        router.push(.product(id: "item7"))
        router.showTab(.cart)
        #expect(router.selectedTab == .cart)
        #expect(router.tabPaths.cart.isEmpty)
        #expect(router.tabPaths.shop == [.product(id: "item7")])
    }

    @Test("Tapping the open tab goes back to its first screen; tapping another just switches")
    func selectingTheOpenTabPopsToRoot() {
        let router = signedIn()
        router.push(.product(id: "item4"))
        router.push(.product(id: "item7"))
        router.select(.cart)
        #expect(router.selectedTab == .cart)
        #expect(router.tabPaths.shop.count == 2)
        router.select(.shop)
        #expect(router.tabPaths.shop.count == 2)
        router.select(.shop)
        #expect(router.selectedTab == .shop)
        #expect(router.tabPaths.shop.isEmpty)
    }

    @Test("Tapping the open tab on its first screen asks that screen to scroll to the top")
    func selectingTheOpenTabAtRootScrollsToTop() {
        let router = signedIn()
        router.push(.product(id: "item4"))
        router.select(.shop)
        #expect(router.scrollToTopRequests[.shop] == nil, "popping back should not also scroll")
        router.select(.shop)
        #expect(router.scrollToTopRequests[.shop] == 1)
        router.select(.shop)
        #expect(router.scrollToTopRequests[.shop] == 2)
        router.select(.cart)
        #expect(router.scrollToTopRequests[.cart] == nil, "switching tabs should not scroll")
    }

    @Test func resetKeepsRoot() {
        let router = signedIn()
        router.push(.product(id: "item4"))
        router.reset()
        #expect(router.root == .homepage)
        #expect(router.tabPaths.shop.isEmpty)
    }

    @Test("Searching fills the query, switches to Search and closes screens pushed there")
    func search() {
        let router = signedIn()
        router.showTab(.search)
        router.push(.product(id: "item4"))
        router.showTab(.shop)
        router.push(.product(id: "item1"))
        router.search(for: "Shirts")
        #expect(router.searchQuery == "Shirts")
        #expect(router.selectedTab == .search)
        #expect(router.tabPaths.search.isEmpty)
        #expect(router.tabPaths.shop == [.product(id: "item1")])
    }

    // MARK: Saving

    @Test("Tab histories survive a Codable round trip")
    func tabPathsAreCodable() throws {
        var paths = TabPaths()
        paths.search = [.product(id: "item4"), .product(id: "item7")]
        paths.cart = [.product(id: "item1")]
        let data = try JSONEncoder().encode(paths)
        #expect(try JSONDecoder().decode(TabPaths.self, from: data) == paths)
    }

    @Test("Restoring drops products that are gone and keeps the rest in order")
    func filteringDropsMissingProducts() {
        var paths = TabPaths()
        paths.shop = [.product(id: "item4"), .product(id: "gone"), .product(id: "item7")]
        let kept = paths.filtered { $0 != .product(id: "gone") }
        #expect(kept.shop == [.product(id: "item4"), .product(id: "item7")])
    }

    @Test("Settings survives a Codable round trip alongside products")
    func settingsIsCodable() throws {
        var paths = TabPaths()
        paths.profile = [.settings, .product(id: "item4")]
        let data = try JSONEncoder().encode(paths)
        #expect(try JSONDecoder().decode(TabPaths.self, from: data) == paths)
    }

    @Test("Restoring keeps Settings and drops products no longer in the catalog")
    func restoringKeepsSettings() {
        var paths = TabPaths()
        paths.profile = [.settings, .product(id: "gone"), .product(id: "item4")]
        let kept = paths.filtered { $0.isRestorable { $0 != "gone" } }
        #expect(kept.profile == [.settings, .product(id: "item4")])
    }

    @Test("Settings is restorable even when no product is known")
    func settingsIsAlwaysRestorable() {
        #expect(TabRoute.settings.isRestorable { _ in false })
        #expect(TabRoute.photoCredits.isRestorable { _ in false })
        #expect(!TabRoute.product(id: "item4").isRestorable { _ in false })
    }

    // MARK: Settings

    @Test("Settings is pushed on the Profile tab, and tapping Profile again goes back")
    func settingsIsPushedOnProfile() {
        let router = signedIn()
        router.select(.profile)
        router.push(.settings)
        #expect(router.tabPaths.profile == [.settings])
        #expect(router.tabPaths.shop.isEmpty)
        router.select(.profile)
        #expect(router.tabPaths.profile.isEmpty)
    }

    @Test("Switching tabs keeps Settings open on Profile")
    func settingsSurvivesTabSwitch() {
        let router = signedIn()
        router.select(.profile)
        router.push(.settings)
        router.select(.shop)
        router.select(.profile)
        #expect(router.tabPaths.profile == [.settings])
    }

    @Test("Leaving Settings for the start screen clears it")
    func signingOutFromSettingsClearsIt() {
        let router = signedIn()
        router.select(.profile)
        router.push(.settings)
        router.replaceWith(.start)
        #expect(router.tabPaths == TabPaths())
        #expect(router.root == .start)
    }

    @Test("A tab survives being saved by name, and an unknown name is ignored",
          arguments: HomeTab.allCases)
    func tabRoundTrips(tab: HomeTab) {
        #expect(HomeTab(rawValue: tab.rawValue) == tab)
        #expect(HomeTab(rawValue: "orders") == nil)
    }
}
