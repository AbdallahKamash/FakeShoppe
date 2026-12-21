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
    // Regression test for audit 1.4: removeLast() on an empty path crashed.
    @Test func popOnEmptyPathDoesNothing() {
        let router = Router()
        router.pop()
        #expect(router.path.isEmpty)
        #expect(router.root == .start)
    }

    @Test func pushThenPop() {
        let router = Router()
        router.push(.signIn)
        router.push(.forgotPassword(email: "ada@example.com"))
        #expect(router.path.count == 2)
        router.pop()
        #expect(router.path.count == 1)
    }

    @Test func replaceWithSetsRootAndClearsPath() {
        let router = Router()
        router.push(.signIn)
        router.push(.forgotPassword(email: "ada@example.com"))
        router.replaceWith(.homepage)
        #expect(router.root == .homepage)
        #expect(router.path.isEmpty)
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
        #expect(router.path.count == 1)
    }

    @Test func resetKeepsRoot() {
        let router = Router()
        router.replaceWith(.homepage)
        router.push(.profile)
        router.reset()
        #expect(router.root == .homepage)
        #expect(router.path.isEmpty)
    }

    @Test("The path is plain data: equal paths compare equal")
    func pathIsTyped() {
        let router = Router()
        router.push(.signIn)
        router.push(.forgotPassword(email: "ada@example.com"))
        #expect(router.path == [.signIn, .forgotPassword(email: "ada@example.com")])
    }

    @Test("Showing a screen on top of the root happens at once, with no delay")
    func showOnTopOfRootIsImmediate() {
        let router = Router()
        router.push(.signIn)
        router.push(.createAccount)
        router.showOnTopOfRoot(.verifyEmail)
        #expect(router.path == [.verifyEmail])
    }

    @Test("Going to the homepage opens it on Shop")
    func homepageOpensOnShop() {
        let router = Router()
        router.selectedTab = .wishlist
        router.replaceWith(.homepage)
        #expect(router.selectedTab == .shop)
    }

    @Test("A tab survives being saved by name, and an unknown name is ignored",
          arguments: [HomeTab.shop, .wishlist, .search, .cart, .profile])
    func tabRoundTrips(tab: HomeTab) {
        #expect(HomeTab(rawValue: tab.rawValue) == tab)
        #expect(HomeTab(rawValue: "orders") == nil)
    }

    @Test("Searching fills the query, switches to Search and closes pushed screens")
    func search() {
        let router = Router()
        router.push(.product(id: "item4"))
        router.search(for: "Shirts")
        #expect(router.searchQuery == "Shirts")
        #expect(router.selectedTab == .search)
        #expect(router.path.isEmpty)
    }

    @Test("A path survives a Codable round trip")
    func pathIsCodable() throws {
        let path: [Route] = [.signIn, .forgotPassword(email: "ada@example.com"), .product(id: "item4")]
        let data = try JSONEncoder().encode(path)
        #expect(try JSONDecoder().decode([Route].self, from: data) == path)
    }
}
