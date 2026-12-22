//
//  BagSyncTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

/// The bag and wishlist kept in step with the server (finding G).
/// One `InMemoryBagService` stands for the server; each `ShopStore` is a device.
@MainActor
@Suite("Bag sync")
struct BagSyncTests {
    private let server = InMemoryBagService()

    private func device() -> ShopStore {
        ShopStore(catalog: .demo, bagService: server,
                  directory: URL.temporaryDirectory.appending(path: "BagSync-\(UUID().uuidString)"),
                  legacyDefaults: nil)
    }

    @Test("A bag built on one device appears on another after signing in")
    func bagFollowsTheUser() async {
        let phone = device()
        await phone.connect(userId: "ada")
        phone.addToCart("item1")
        phone.addToCart("item1")
        phone.toggleWishlist("item2")
        await phone.waitForPushes()

        let tablet = device()
        await tablet.connect(userId: "ada")
        #expect(tablet.quantity(of: "item1") == 2)
        #expect(tablet.wishlist == ["item2"])
    }

    @Test("A guest's bag is added to the account's bag on sign-in")
    func guestBagMerges() async throws {
        try await server.setQuantity(9, of: "item1", userId: "ada")
        let phone = device()
        phone.addToCart("item1")
        phone.addToCart("item1")
        phone.addToCart("item3")

        await phone.connect(userId: "ada")

        #expect(phone.quantity(of: "item1") == ShopStore.maxQuantity)
        #expect(phone.quantity(of: "item3") == 1)
        #expect(server.bags["ada"]?.first { $0.itemID == "item3" }?.quantity == 1)
    }

    @Test("Another user's bag left on the device never reaches this account")
    func otherUsersBagIsDropped() async {
        let phone = device()
        await phone.connect(userId: "ada")
        phone.addToCart("item1")
        await phone.waitForPushes()

        await phone.connect(userId: "bob")

        #expect(phone.cart.isEmpty)
        #expect(server.bags["bob"] ?? [] == [])
    }

    @Test("Reconnecting the same user doesn't double the bag")
    func reconnectDoesNotDouble() async {
        let phone = device()
        await phone.connect(userId: "ada")
        phone.addToCart("item1")
        await phone.waitForPushes()
        phone.reset()
        await phone.connect(userId: "ada")
        #expect(phone.quantity(of: "item1") == 1)
    }

    @Test("Removing and clearing reach the server")
    func removalsSync() async {
        let phone = device()
        await phone.connect(userId: "ada")
        phone.addToCart("item1")
        phone.addToCart("item2")
        phone.removeFromCart("item1")
        await phone.waitForPushes()
        #expect(server.bags["ada"]?.map(\.itemID) == ["item2"])

        phone.clearCart()
        await phone.waitForPushes()
        #expect(server.bags["ada"] == [])
    }

    @Test("Offline at sign-in, the device keeps its bag and sends nothing")
    func offlineKeepsLocalBag() async {
        let phone = device()
        phone.addToCart("item1")
        server.nextError = URLError(.notConnectedToInternet)
        await phone.connect(userId: "ada")
        #expect(phone.quantity(of: "item1") == 1)
        #expect(server.bags["ada"] == nil)
    }

    @Test("Signing out clears the bag on the device but not on the server")
    func signOutClearsDevice() async {
        let phone = device()
        await phone.connect(userId: "ada")
        phone.addToCart("item1")
        await phone.waitForPushes()
        phone.reset()
        #expect(phone.cart.isEmpty)
        #expect(server.bags["ada"]?.count == 1)
    }

    @Test("A session that ends elsewhere clears the account's bag, but never a guest's own")
    func sessionEndedElsewhere() async {
        let phone = device()
        await phone.connect(userId: "ada")
        phone.addToCart("item1")
        phone.toggleWishlist("item2")
        await phone.waitForPushes()
        phone.sessionEnded()
        #expect(phone.cart.isEmpty && phone.wishlist.isEmpty)
        #expect(server.bags["ada"]?.count == 1)

        phone.addToCart("item3")
        phone.sessionEnded()
        #expect(phone.quantity(of: "item3") == 1)
    }

    @Test("A bag saved before bags synced isn't merged into whoever signs in next")
    func legacyBagIsDropped() async throws {
        let directory = URL.temporaryDirectory.appending(path: "BagSync-\(UUID().uuidString)")
        let legacy = #"{"cart":[{"itemID":"item4","quantity":2}],"wishlist":["item2"],"recentlyViewed":["item3"]}"#
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(legacy.utf8).write(to: CodableFile<ShopStore.Snapshot>("shop", in: directory).url)

        let phone = ShopStore(catalog: .demo, bagService: server, directory: directory, legacyDefaults: nil)
        #expect(phone.quantity(of: "item4") == 2)
        await phone.connect(userId: "ada")

        #expect(phone.cart.isEmpty)
        #expect(phone.wishlist.isEmpty)
        #expect(server.bags["ada"] == nil)
    }

    @Test("A guest's bag saved by this version is still merged after a relaunch")
    func savedGuestBagMerges() async {
        let directory = URL.temporaryDirectory.appending(path: "BagSync-\(UUID().uuidString)")
        let before = ShopStore(catalog: .demo, bagService: server, directory: directory, legacyDefaults: nil)
        before.addToCart("item1")

        let after = ShopStore(catalog: .demo, bagService: server, directory: directory, legacyDefaults: nil)
        await after.connect(userId: "ada")
        #expect(after.quantity(of: "item1") == 1)
        #expect(server.bags["ada"]?.count == 1)
    }

    @Test("A change made offline is queued, kept over a relaunch, and sent later")
    func offlineChangeIsSentLater() async {
        let directory = URL.temporaryDirectory.appending(path: "BagSync-\(UUID().uuidString)")
        let phone = ShopStore(catalog: .demo, bagService: server, directory: directory, legacyDefaults: nil)
        await phone.connect(userId: "ada")
        server.nextError = URLError(.notConnectedToInternet)
        phone.toggleWishlist("item2")
        await phone.waitForPushes()
        #expect(phone.isWishlisted("item2"))
        #expect(!phone.isSynced)

        let relaunched = ShopStore(catalog: .demo, bagService: server, directory: directory, legacyDefaults: nil)
        await relaunched.sync(userId: "ada")
        #expect(relaunched.isWishlisted("item2"))
        #expect(relaunched.isSynced)
        #expect(server.wishlists["ada"] == ["item2"])
    }

    @Test("A change the server refuses is rolled back")
    func refusedChangeRollsBack() async {
        let phone = device()
        await phone.connect(userId: "ada")
        phone.addToCart("item1")
        await phone.waitForPushes()
        struct Refused: Error {}
        server.nextError = Refused()
        phone.toggleWishlist("item2")
        #expect(phone.isWishlisted("item2"))
        await phone.waitForPushes()
        #expect(!phone.isWishlisted("item2"))
        #expect(phone.quantity(of: "item1") == 1)
    }

    @Test("A guest's bag is added once, even when the connection drops halfway")
    func interruptedMergeDoesNotDouble() async throws {
        try await server.setQuantity(2, of: "item1", userId: "ada")
        let phone = device()
        phone.addToCart("item1")
        phone.addToCart("item3")
        await phone.connect(userId: "ada")
        await phone.sync(userId: "ada")
        await phone.sync(userId: "ada")
        #expect(phone.quantity(of: "item1") == 3)
        #expect(server.bags["ada"]?.first { $0.itemID == "item1" }?.quantity == 3)
    }
}
