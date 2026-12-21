//
//  DeepLinkTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

/// Every link shape the app accepts, and the broken ones it must ignore.
/// (The email-link regression tests live in FakeShoppeTests.swift, suite "Deep links".)
@MainActor
@Suite("Deep link shapes")
struct DeepLinkShapeTests {
    @Test("Each link shape parses to its place", arguments: [
        // Email links, unchanged.
        ("fakeshoppe://recovery", DeepLink.passwordRecovery),
        ("FakeShoppe://recovery#access_token=abc&type=recovery", .passwordRecovery),
        ("fakeshoppe://signup?code=123", .signupConfirmation),
        // Custom scheme. `fakeshoppe://product/<id>` is what the product page shares.
        ("fakeshoppe://product/item4", .product(id: "item4")),
        ("FakeShoppe://PRODUCT/Item4", .product(id: "Item4")),
        ("fakeshoppe://product/item4/", .product(id: "item4")),
        ("fakeshoppe://product/item%204", .product(id: "item 4")),
        ("fakeshoppe://collection/summer-sale", .collection(slug: "summer-sale")),
        ("fakeshoppe://order/A1B2", .order(id: "A1B2")),
        ("fakeshoppe://bag", .bag),
        ("fakeshoppe://bag/", .bag),
        ("fakeshoppe://cart", .bag),
        ("fakeshoppe://search?q=shirts", .search(query: "shirts")),
        ("fakeshoppe://search?q=Red%20Shoes", .search(query: "Red Shoes")),
        ("fakeshoppe://search?q=%20watch%20", .search(query: "watch")),
        ("fakeshoppe://search?other=1&q=hat", .search(query: "hat")),
        // Web links (universal links), on any host.
        ("https://fakeshoppe.example/p/item4", .product(id: "item4")),
        ("https://www.example.com/p/item4/", .product(id: "item4")),
        ("https://example.com/P/item4", .product(id: "item4")),
        ("https://example.com/c/summer-sale", .collection(slug: "summer-sale")),
        ("https://example.com/orders/A1B2", .order(id: "A1B2")),
        ("https://example.com/p/item4?utm_source=notes", .product(id: "item4")),
    ])
    func parses(_ string: String, expected: DeepLink) throws {
        let url = try #require(URL(string: string))
        #expect(DeepLink(url: url) == expected)
    }

    @Test("Broken or unknown links are ignored", arguments: [
        "fakeshoppe://product",
        "fakeshoppe://product/",
        "fakeshoppe://product/a/b",
        "fakeshoppe://collection",
        "fakeshoppe://order",
        "fakeshoppe://order/1/2",
        "fakeshoppe://bag/item4",
        "fakeshoppe://search",
        "fakeshoppe://search?q=",
        "fakeshoppe://search?q=%20%20",
        "fakeshoppe://search/shirts?q=x",
        "fakeshoppe://p/item4",         // the short forms are web-only
        "fakeshoppe://unknown",
        "fakeshoppe://",
        "https://example.com",
        "https://example.com/",
        "https://example.com/p",
        "https://example.com/p/",
        "https://example.com/p/a/b",
        "https://example.com/x/1",
        "https://example.com/product/item4",
        "https://recovery.example.com",
        "http://example.com/p/item4",   // universal links are https only
        "otherapp://product/item4",
        "mailto:someone@example.com",
    ])
    func ignores(_ string: String) throws {
        let url = try #require(URL(string: string))
        #expect(DeepLink(url: url) == nil)
    }

    @Test("Only sign-up and recovery are email links")
    func emailLinks() {
        #expect(DeepLink.passwordRecovery.isEmailLink)
        #expect(DeepLink.signupConfirmation.isEmailLink)
        let shopLinks: [DeepLink] = [.product(id: "item4"), .collection(slug: "s"), .order(id: "1"),
                                     .bag, .search(query: "hat")]
        #expect(shopLinks.allSatisfy { !$0.isEmailLink })
    }
}

@MainActor
@Suite("Router: deep links")
struct RouterDeepLinkTests {
    private func signedIn() -> Router {
        let router = Router()
        router.replaceWith(.homepage)
        return router
    }

    @Test("A product link opens the Shop tab with only that product pushed")
    func productOpensInShop() {
        let router = signedIn()
        router.push(.product(id: "item1"))
        router.select(.wishlist)
        router.push(.product(id: "item7"))
        router.open(.product(id: "item4"))
        #expect(router.selectedTab == .shop)
        #expect(router.tabPaths.shop == [.product(id: "item4")])
        #expect(router.tabPaths.wishlist == [.product(id: "item7")], "other tabs keep their history")
    }

    @Test("Opening the same product link twice doesn't stack two pages")
    func productLinkDoesNotStack() {
        let router = signedIn()
        router.open(.product(id: "item4"))
        router.open(.product(id: "item4"))
        #expect(router.tabPaths.shop == [.product(id: "item4")])
    }

    @Test("An unknown product opens the Shop tab without pushing a page")
    func unknownProduct() {
        let router = signedIn()
        router.select(.cart)
        router.open(.product(id: "gone")) { $0 != "gone" }
        #expect(router.selectedTab == .shop)
        #expect(router.tabPaths.shop.isEmpty)
    }

    @Test("An order link opens the order, or the list when the id isn't one")
    func orderLinks() {
        let router = Router()
        router.replaceWith(.homepage)
        let id = UUID()
        router.open(.order(id: id.uuidString))
        #expect(router.selectedTab == .profile)
        #expect(router.tabPaths.profile == [.order(id: id)])
        router.open(.order(id: "A1B2"))
        #expect(router.tabPaths.profile == [.orders])
    }

    @Test("Bag and unknown collection links open their tabs on the first screen", arguments: [
        (DeepLink.bag, HomeTab.cart),
        (.collection(slug: "summer-sale"), .shop),
    ])
    func tabLinks(link: DeepLink, tab: HomeTab) {
        let router = signedIn()
        router.select(tab)
        router.push(.product(id: "item4"))
        router.select(.search)
        router.open(link)
        #expect(router.selectedTab == tab)
        #expect(router.tabPaths[tab].isEmpty)
    }

    @Test("A search link fills the query and opens Search")
    func searchLink() {
        let router = signedIn()
        router.select(.search)
        router.push(.product(id: "item4"))
        router.select(.shop)
        router.open(.search(query: "Watches"))
        #expect(router.searchQuery == "Watches")
        #expect(router.selectedTab == .search)
        #expect(router.tabPaths.search.isEmpty)
    }

    @Test("Shop links are ignored while signed out, so the sign-in flow isn't skipped", arguments: [
        DeepLink.product(id: "item4"), .bag, .search(query: "hat"), .collection(slug: "s"), .order(id: "1"),
    ])
    func ignoredWhenSignedOut(link: DeepLink) {
        let router = Router()
        router.push(.signIn)
        router.open(link)
        #expect(router.root == .start)
        #expect(router.authPath == [.signIn])
        #expect(router.tabPaths == TabPaths())
        #expect(router.searchQuery.isEmpty)
    }

    @Test("Shop links are ignored on Welcome too")
    func ignoredOnWelcome() {
        let router = Router()
        router.replaceWith(.welcome)
        router.open(.bag)
        #expect(router.root == .welcome)
        #expect(router.selectedTab == .shop)
    }

    @Test("Email links don't move the tabs")
    func emailLinksDoNothingHere() {
        let router = signedIn()
        router.select(.wishlist)
        router.open(.passwordRecovery)
        router.open(.signupConfirmation)
        #expect(router.root == .homepage)
        #expect(router.selectedTab == .wishlist)
    }

    @Test("On a cold launch, a link waits for the launch check and wins over the restored place")
    func coldLaunchLinkWaitsForReady() {
        let router = Router()
        // The URL arrives before the launch check has picked the root.
        router.whenReady { router.open(.product(id: "item4")) }
        #expect(router.tabPaths == TabPaths())
        // The launch check finds a stored session and restores the last place.
        router.replaceWith(.homepage)
        router.selectedTab = .wishlist
        router.tabPaths.wishlist = [.product(id: "item7")]
        router.markReady()
        #expect(router.selectedTab == .shop)
        #expect(router.tabPaths.shop == [.product(id: "item4")])
        #expect(router.tabPaths.wishlist == [.product(id: "item7")])
    }

    @Test("On a cold launch signed out, a queued shop link does nothing")
    func coldLaunchSignedOut() {
        let router = Router()
        router.whenReady { router.open(.bag) }
        router.markReady()
        #expect(router.root == .start)
        #expect(router.tabPaths == TabPaths())
    }
}
