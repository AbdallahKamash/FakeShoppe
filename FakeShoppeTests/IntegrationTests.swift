//
//  IntegrationTests.swift
//  FakeShoppeTests
//

import CoreSpotlight
import Foundation
import Testing
@testable import FakeShoppe

@Suite("Widgets, Siri, Spotlight and links")
@MainActor
struct IntegrationTests {
    private func makeStore() throws -> SharedStore {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return SharedStore(directory: directory)
    }

    private func makeShop() -> ShopStore {
        ShopStore(directory: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString), legacyDefaults: nil)
    }

    private func order(_ status: Order.Status, placed: TimeInterval = 0) -> Order {
        Order(id: UUID(), number: "FS-1", status: status, subtotalCents: 100, shippingCents: 0, discountCents: 0, totalCents: 100,
              promoCode: nil, address: nil, placedAt: Date(timeIntervalSince1970: placed), statusChangedAt: Date(timeIntervalSince1970: placed))
    }

    @Test("The app and its extension share an App Group")
    func appGroup() {
        #expect(SharedStore.group != nil)
    }

    @Test("Every link the widgets and Siri use opens its place", arguments: [
        (ShopLink.bag, DeepLink.bag), (ShopLink.scan, .scan), (ShopLink.sale, .sale), (ShopLink.shop, .shop),
        (ShopLink.product("item4"), .product(id: "item4")), (ShopLink.search("red & blue"), .search(query: "red & blue")),
    ])
    func links(_ url: URL, _ expected: DeepLink) {
        #expect(DeepLink(url: url) == expected)
    }

    @Test("Scan opens Search with the scanner; the sale opens its grid")
    func newPlaces() {
        let router = Router()
        router.root = .homepage
        router.open(.scan)
        #expect(router.selectedTab == .search && router.isScanning)
        router.open(.sale)
        #expect(router.selectedTab == .shop && router.tabPaths.shop == [.products(.flashSale)])
    }

    @Test("A sale takes two entries, no sale takes one, and it is over at its end")
    func timeline() {
        let now = Date(timeIntervalSince1970: 1000)
        let running = WidgetSnapshot(saleEndsAt: now.addingTimeInterval(60))
        let entries = ShopTimeline.entries(for: running, now: now)
        #expect(entries.map(\.date) == [now, now.addingTimeInterval(60)])
        #expect(running.isSaleRunning(at: entries[0].date))
        #expect(!running.isSaleRunning(at: entries[1].date))
        #expect(ShopTimeline.entries(for: WidgetSnapshot(saleEndsAt: now.addingTimeInterval(-1)), now: now).count == 1)
        #expect(ShopTimeline.entries(for: WidgetSnapshot(), now: now).count == 1)
    }

    @Test("Each status is one step further; a cancelled order has none")
    func progress() {
        #expect(Order.Status.journey.map { order($0).progress?.step } == [1, 2, 3, 4, 5])
        #expect(order(.delivered).progress?.isDone == true)
        #expect(order(.outForDelivery).progress?.isDone == false)
        #expect(order(.cancelled).progress == nil)
    }

    @Test("Widgets show the newest order still on its way, and the saved products")
    func snapshot() {
        let shop = makeShop()
        shop.toggleWishlist("item2")
        let newest = order(.shipped, placed: 20)
        let snapshot = WidgetSync.snapshot(shop: shop, favorites: [], orders: [order(.placed, placed: 10), newest, order(.delivered, placed: 30)], sale: .bundled)
        #expect(snapshot.delivery?.id == newest.id)
        #expect(snapshot.wishlist.map(\.id) == ["item2"])
        #expect(snapshot.picks.count == WidgetSync.productCount)
        #expect(WidgetSync.snapshot(shop: shop, favorites: [], orders: [order(.delivered)], sale: .bundled).delivery == nil)
    }

    @Test("A heart tapped in the widget reaches the wishlist once; tapping twice changes nothing")
    func hearts() throws {
        let store = try makeStore()
        let shop = makeShop()
        shop.toggleWishlist("item2")
        shop.toggleWishlist("item4")
        try store.setHeart(false, of: "item2")
        #expect(!store.isSaved("item2") && store.isSaved("item4"))
        WidgetSync.takeHearts(into: shop, from: store)
        #expect(shop.wishlist == ["item4"])
        #expect(store.pendingHearts.isEmpty)
        try store.setHeart(false, of: "item4")
        try store.setHeart(true, of: "item4")
        WidgetSync.takeHearts(into: shop, from: store)
        #expect(shop.wishlist == ["item4"])
    }

    @Test("Signing out leaves nothing for the widgets")
    func clear() throws {
        let store = try makeStore()
        try store.save(.sample)
        try store.setHeart(false, of: "item2")
        try store.savePhoto(Data([1]), of: "item2")
        store.clear()
        #expect(store.snapshot == WidgetSnapshot() && store.pendingHearts.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: store.photoURL(of: "item2").path))
    }

    @Test("A Spotlight result and a screen handed over open the same link")
    func activities() throws {
        let product = try #require(Catalog.item(id: "item4"))
        let id = SpotlightIndex.item(for: product).uniqueIdentifier
        let found = NSUserActivity(activityType: CSSearchableItemActionType)
        found.userInfo = [CSSearchableItemActivityIdentifier: id]
        let handed = NSUserActivity(activityType: ShopUserActivity.viewProduct)
        ShopUserActivity.fill(handed, title: product.name, link: ShopLink.product("item4"), isPublicProduct: true)
        for activity in [found, handed] {
            #expect(ShopUserActivity.link(in: activity).flatMap(DeepLink.init(url:)) == .product(id: "item4"))
        }
    }

    @Test("Siri finds products by part of their name, and answers about the order")
    func intents() async throws {
        #expect(try await ProductEntityQuery().entities(matching: "denim").contains { $0.id == "item4" })
        #expect(try await ProductEntityQuery().entities(for: ["item4", "gone"]).map(\.id) == ["item4"])
        #expect(TrackOrderIntent.answer(for: nil) == "You have no order on its way.")
        #expect(TrackOrderIntent.answer(for: WidgetSnapshot.sample.delivery) == "Order FS-10482: Shipped. Arrives tomorrow.")
    }

    @Test("Each step counts once per visit, and not at all once turned off")
    func events() async throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let service = InMemoryEventService()
        let log = EventLog(service: service, defaults: defaults)
        await log.record(.viewProduct)?.value
        await log.record(.viewProduct)?.value
        await log.record(.addToBag)?.value
        #expect(service.events.map(\.event) == [.viewProduct, .addToBag])
        #expect(Set(service.events.map(\.visit)).count == 1)
        defaults.set(false, forKey: EventLog.isOnKey)
        #expect(log.record(.placeOrder) == nil)
    }

    @Test("The shop reports the whole way from a product to an order")
    func funnel() async {
        let shop = makeShop()
        var events: [ShopEvent] = []
        shop.onEvent = { events.append($0) }
        shop.markViewed("item4")
        shop.addToCart("item4")
        shop.onEvent(.startCheckout)
        await shop.bagWasOrdered()
        #expect(events == ShopEvent.allCases)
    }

    @Test("Signing out takes this phone off the account first")
    func push() async {
        let service = InMemoryAccountService()
        let push = PushRegistration()
        await push.start(with: service)
        await push.received(Data([0xAB, 0x01]))
        #expect(service.devices == ["ab01"])
        await push.stop()
        #expect(service.devices.isEmpty)
        await push.received(Data([0xAB, 0x01]))
        #expect(service.devices.isEmpty, "an address arriving after sign-out is not sent")
    }

    @Test("Signing out runs what needs the session before ending it")
    func signOutOrder() async {
        let stores = AppEnvironment.inMemory(auth: InMemoryAuthService(sessionUser: DebugLaunch.demoUser)).makeAccountStores()
        var wasSignedIn = false
        stores.coordinator.willSignOut = { wasSignedIn = stores.session.currentUser != nil }
        await stores.session.refresh()
        await stores.coordinator.signOut()
        #expect(wasSignedIn && stores.session.currentUser == nil)
    }

    @Test("A notification opens its order")
    func notification() {
        let id = UUID()
        #expect(AppDelegate.link(in: ["link": "fakeshoppe://order/\(id.uuidString.lowercased())"]).flatMap(DeepLink.init(url:)) == .order(id: id.uuidString.lowercased()))
        #expect(AppDelegate.link(in: [:]) == nil)
    }

    @Test("Only the newest reports are kept")
    func reports() throws {
        let inbox = DiagnosticsInbox(directory: try makeStore().directory.appending(path: "Diagnostics"))
        for day in 1...7 { inbox.save(Data("{}".utf8), at: Date(timeIntervalSince1970: 1_800_000_000 + Double(day) * 86_400)) }
        #expect(inbox.reports.count == DiagnosticsInbox.keptReports)
        #expect(inbox.reports.first?.lastPathComponent.contains("\(1_800_000_000 + 7 * 86_400)") == true)
    }

    @Test("Both privacy manifests are in the app")
    func privacyManifests() throws {
        let plugIns = try #require(Bundle.main.builtInPlugInsURL)
        let urls = [Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"),
                    plugIns.appending(path: "FakeShoppeWidgets.appex/PrivacyInfo.xcprivacy")]
        for url in urls {
            let plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: try #require(url)), format: nil) as? [String: Any]
            #expect(plist?["NSPrivacyTracking"] as? Bool == false)
        }
    }
}
