//
//  CheckoutTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@Suite("Checkout")
@MainActor
struct CheckoutTests {
    @MainActor
    private struct Shop {
        let store: ShopStore
        let orders: InMemoryOrderService
        let addresses: InMemoryAddressService
        let bag: InMemoryBagService
    }

    private static let user = "ada"

    /// A signed-in shop with one Black Oversized Tee (not on sale) in the bag.
    private func makeShop() async throws -> Shop {
        let bag = InMemoryBagService()
        let store = ShopStore(bagService: bag, directory: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString),
                              legacyDefaults: nil)
        await store.connect(userId: Self.user)
        let item = try #require(Catalog.all.first { !Catalog.flashSaleIDs.contains($0.id) })
        store.addToCart(item.id)
        await store.waitForPushes()
        return Shop(store: store, orders: InMemoryOrderService(bag: bag) { Self.user },
                    addresses: InMemoryAddressService(), bag: bag)
    }

    private func makeModel() -> CheckoutModel {
        let model = CheckoutModel(name: "Ada Lovelace")
        model.draft.line1 = "1 Way"
        model.draft.city = "London"
        model.draft.postcode = "N1 1AA"
        model.draft.country = "GB"
        model.card.number = DemoCard.example
        return model
    }

    private func place(_ model: CheckoutModel, in shop: Shop, userID: String? = user) async {
        await model.placeOrder(shop: shop.store, userID: userID, orders: shop.orders, addresses: shop.addresses)
    }

    @Test("Closing asks only when something was typed")
    func entries() {
        let model = CheckoutModel(name: "Ada Lovelace")
        #expect(!model.hasEntries)
        model.draft.city = "Amman"
        #expect(model.hasEntries)
        model.draft.city = ""
        model.card.number = "4242"
        #expect(model.hasEntries)
    }

    @Test("Each step opens only when the one before it is complete")
    func steps() {
        let model = CheckoutModel(name: "Ada")
        #expect(model.finishDelivery() == .line1)
        #expect(model.step == .delivery)
        #expect(!model.draft.cityError.isEmpty)
        model.draft.line1 = "1 Way"
        model.draft.city = "London"
        model.draft.postcode = "N1"
        #expect(model.finishDelivery() == nil)
        #expect(model.step == .payment)
        #expect(!model.finishPayment())
        #expect(model.step == .payment)
        model.card.number = DemoCard.example
        #expect(model.finishPayment())
        #expect(model.step == .review)
        model.edit(.delivery)
        #expect(model.step == .delivery)
        #expect(model.draft.line1 == "1 Way")
    }

    @Test("Placing an order empties the bag, keeps the address and shows the server's order")
    func placesOrder() async throws {
        let shop = try await makeShop()
        let total = shop.store.totals().totalCents
        let model = makeModel()
        await place(model, in: shop)
        let order = try #require(model.placedOrder)
        #expect(order.totalCents == total)
        #expect(order.paymentLabel == "Demo card 4242")
        #expect(shop.store.cart.isEmpty)
        #expect(shop.bag.bags[Self.user]?.isEmpty == true)
        #expect(shop.addresses.saved.map(\.address.line1) == ["1 Way"])
        #expect(shop.addresses.saved.first?.isDefault == true)
    }

    @Test("A retry after a lost answer returns the first order, even from a new checkout")
    func placesOnce() async throws {
        let shop = try await makeShop()
        let key = shop.store.checkoutKey
        let total = shop.store.totals().totalCents
        // The order went through, but the answer never arrived.
        let first = try await shop.orders.placeOrder(OrderRequest(address: makeModel().address, delivery: .standard, paymentLabel: "Demo card 4242",
                                                                  expectedTotalCents: total, idempotencyKey: key))
        let model = makeModel()
        await place(model, in: shop)
        #expect(model.placedOrder?.id == first.id)
        #expect(try await shop.orders.orders().count == 1)
        #expect(shop.store.checkoutKey != key)
    }

    @Test("A changed price is shown first, and only ordered once agreed to")
    func priceChange() async throws {
        let shop = try await makeShop()
        shop.orders.nextError = OrderFailure.priceChanged(totalCents: 4321)
        let model = makeModel()
        let shown = shop.store.totals().totalCents
        await place(model, in: shop)
        #expect(model.failure == .priceChanged(totalCents: 4321))
        #expect(model.previousTotalCents == shown)
        #expect(model.totalCents(in: shop.store) == 4321)
        #expect(model.placedOrder == nil)
        #expect(!shop.store.cart.isEmpty)
        #expect(model.draft.line1 == "1 Way")
        // Another delivery option makes that total out of date.
        model.delivery = .express
        #expect(model.agreedTotalCents == nil)
    }

    @Test("Offline, a stockout and being signed out keep everything")
    func failures() async throws {
        let shop = try await makeShop()
        let model = makeModel()
        shop.orders.nextError = URLError(.notConnectedToInternet)
        await place(model, in: shop)
        #expect(model.failure == .offline)
        shop.orders.soldOut = Set(shop.store.cart.map(\.itemID))
        await place(model, in: shop)
        #expect(model.failure == .outOfStock(productID: shop.store.cart[0].itemID))
        await place(model, in: shop, userID: nil)
        #expect(model.failure == .notSignedIn)
        #expect(shop.store.cart.count == 1)
        #expect(model.placedOrder == nil)
    }

    @Test("The saved default address is chosen, unless a new one was started")
    func savedAddresses() async {
        let saved = SavedAddress(address: ShippingAddress(name: "Ada", line1: "2 Way", line2: nil, city: "Paris", postcode: "75001", country: "FR"), isDefault: true)
        let service = InMemoryAddressService(saved: [saved])
        let model = CheckoutModel()
        await model.loadAddresses(from: service)
        #expect(model.address == saved.address)
        #expect(model.finishDelivery() == nil)
        let started = makeModel()
        await started.loadAddresses(from: service)
        #expect(started.selectedAddressID == nil)
    }

    @Test("Server codes become words", arguments: [
        ("invalid_promo_code", OrderFailure.invalidPromoCode), ("expired_promo_code", .expiredPromoCode),
        ("out_of_stock: item4", .outOfStock(productID: "item4")), ("price_changed: 1200", .priceChanged(totalCents: 1200)),
        ("too_many_orders", .tooManyOrders), ("already_reviewed", .alreadyReviewed),
        ("Could not find the function public.place_order", .unavailable),
    ])
    func serverMessages(_ message: String, _ failure: OrderFailure) {
        #expect(OrderFailure(serverMessage: message) == failure)
        #expect(!failure.message.isEmpty)
    }

    @Test("A written address is taken apart")
    func suggestion() {
        let place = AddressSuggestion.Place(fullAddress: "1 Infinite Loop\nCupertino, CA 95014\nUnited States", city: "Cupertino", country: "US")
        #expect(place.street == "1 Infinite Loop")
        #expect(place.city == "Cupertino")
        #expect(place.postcode == "95014")
    }

    @Test("Saving for later and moving back never makes duplicates")
    func savedForLater() async throws {
        let shop = try await makeShop()
        let id = shop.store.cart[0].itemID
        shop.store.saveForLater(shop.store.cart[0].id)
        #expect(shop.store.cart.isEmpty)
        #expect(shop.store.wishlist == [id])
        shop.store.moveToCart(id)
        #expect(shop.store.cart.map(\.itemID) == [id])
        #expect(shop.store.wishlist.isEmpty)
    }

    @Test("A guest who signs in at checkout comes back to the bag")
    func guestReturns() {
        let router = Router()
        router.replaceWith(.homepage)
        router.signIn(with: .signIn, returningTo: .cart)
        #expect(router.root == .start)
        #expect(router.authPath == [.signIn])
        router.replaceWith(.welcome)
        router.replaceWith(.homepage)
        #expect(router.selectedTab == .cart)
        router.replaceWith(.homepage)
        #expect(router.selectedTab == .shop)
    }
}

@Suite("Orders")
@MainActor
struct OrderStoreTests {
    private let user = "ada"

    private func order(_ status: Order.Status, placed: Date = Date(timeIntervalSince1970: 1_000_000)) -> Order {
        let id = UUID()
        return Order(id: id, number: "FS-1", status: status, subtotalCents: 1000, shippingCents: 0, discountCents: 0, totalCents: 1000,
                     promoCode: nil, address: nil, placedAt: placed, statusChangedAt: placed.addingTimeInterval(60),
                     items: [OrderItem(orderId: id, line: 1, productId: "item4", name: "Tee", size: nil, color: nil, priceCents: 1000, quantity: 1)])
    }

    @Test("The timeline marks reached steps and dates what it can")
    func timeline() {
        let shipped = order(.shipped)
        let packedAt = shipped.placedAt.addingTimeInterval(30)
        let steps = OrderTimeline.steps(for: shipped, events: [OrderEvent(status: .packed, happenedAt: packedAt)])
        #expect(steps.map(\.isDone) == [true, true, true, false, false])
        #expect(steps.map(\.date) == [shipped.placedAt, packedAt, shipped.statusChangedAt, nil, nil])
        #expect(OrderTimeline.steps(for: order(.cancelled), events: []).map(\.status) == [.placed, .cancelled])
    }

    @Test("Orders move along, survive offline and are forgotten on sign-out")
    func follow() async throws {
        let bag = InMemoryBagService()
        let item = try #require(Catalog.item(id: "item4"))
        try await bag.setQuantity(1, of: item.id, variant: nil, userId: user)
        let user = user
        let service = InMemoryOrderService(bag: bag) { user }
        var clock = Date(timeIntervalSince1970: 2_000_000)
        service.now = { clock }
        let price = FlashSale.bundled.currentPriceCents(for: item)
        let placed = try await service.placeOrder(OrderRequest(
            address: ShippingAddress(name: "A", line1: "1", line2: nil, city: "L", postcode: "N", country: "GB"), delivery: .pickup,
            paymentLabel: "Demo card 4242", expectedTotalCents: price, idempotencyKey: UUID()))
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let store = OrderStore(service: service, directory: directory)
        let following = Task { await store.follow(userID: user) }
        try await waitUntil { store.order(id: placed.id)?.status == .placed }
        clock += 16 * 60
        await store.load()
        #expect(store.order(id: placed.id)?.status == .delivered)
        #expect(store.toReview.map(\.productId) == ["item4"])
        try await store.review(OrderLineID(orderID: placed.id, line: 1), rating: 5, text: "")
        #expect(store.toReview.isEmpty)
        following.cancel()

        // A relaunch without a connection still shows them.
        service.nextError = URLError(.notConnectedToInternet)
        let offline = OrderStore(service: service, directory: directory)
        let followingOffline = Task { await offline.follow(userID: user) }
        try await waitUntil { offline.orders.count == 1 }
        followingOffline.cancel()

        await store.follow(userID: nil)
        #expect(store.orders.isEmpty)
        let next = OrderStore(service: service, directory: directory)
        await next.follow(userID: nil)
        #expect(next.orders.isEmpty)
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        for _ in 0..<200 where !condition() { try await Task.sleep(for: .milliseconds(10)) }
        #expect(condition())
    }

    @Test("Deleting an address the server refuses brings it back")
    func addresses() async throws {
        let first = SavedAddress(address: ShippingAddress(name: "A", line1: "1", line2: nil, city: "L", postcode: "N", country: "GB"))
        let second = SavedAddress(address: ShippingAddress(name: "B", line1: "2", line2: nil, city: "L", postcode: "N", country: "GB"))
        let service = InMemoryAddressService()
        let model = AddressesModel(service: service)
        await model.load()
        try await model.save(first)
        #expect(model.addresses.first?.isDefault == true)
        try await model.save(second)
        try await model.makeDefault(second)
        #expect(model.addresses.map(\.address.name) == ["B", "A"])
        #expect(model.addresses.map(\.isDefault) == [true, false])
        service.nextError = URLError(.notConnectedToInternet)
        await #expect(throws: URLError.self) { try await model.delete(first) }
        #expect(model.addresses.count == 2)
        try await model.delete(first)
        #expect(model.addresses.map(\.address.name) == ["B"])
    }
}
