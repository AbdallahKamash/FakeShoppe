//
//  InMemoryOrderService.swift
//  FakeShoppe
//

import Foundation

/// An `OrderService` in memory that follows the server's rules: it prices the bag held by
/// the fake bag service, returns the first order for a repeated key, and moves orders
/// along as time passes. For the Demo build, previews and tests.
final class InMemoryOrderService: OrderService {
    private let bag: InMemoryBagService
    private let catalog: BundledCatalogService
    private let userID: () -> String?
    /// The current time; tests move it.
    var now: () -> Date = Date.init
    var sale: FlashSale = .bundled
    /// Products that can't be ordered, for tests.
    var soldOut: Set<String> = []
    /// Thrown by the next call when set, then cleared.
    var nextError: Error?

    private var placed: [String: [(order: Order, key: UUID)]] = [:]
    private var reviewed: Set<OrderLineID> = []
    private var nextNumber = 10_001
    private var listeners: [UUID: AsyncStream<Void>.Continuation] = [:]

    /// Minutes until each status, as in `advance_demo_orders`.
    private static let schedule: [(Order.Status, Double)] = [(.placed, 0), (.packed, 2), (.shipped, 5), (.outForDelivery, 10), (.delivered, 15)]

    init(bag: InMemoryBagService, catalog: BundledCatalogService = BundledCatalogService(), userID: @escaping () -> String?) {
        self.bag = bag
        self.catalog = catalog
        self.userID = userID
    }

    private func signedInUser() throws -> String {
        if let error = nextError {
            nextError = nil
            throw error
        }
        guard let id = userID() else { throw OrderFailure.notSignedIn }
        return id
    }

    func placeOrder(_ request: OrderRequest) async throws -> Order {
        let user = try signedInUser()
        if let first = placed[user]?.first(where: { $0.key == request.idempotencyKey }) { return first.order }
        guard request.address.isComplete else { throw OrderFailure.invalidAddress }
        let lines = bag.bags[user] ?? []
        guard !lines.isEmpty else { throw OrderFailure.emptyBag }
        let promo = try request.promoCode.map(promoCode)
        if let missing = lines.first(where: { soldOut.contains($0.itemID) }) {
            throw OrderFailure.outOfStock(productID: missing.itemID)
        }

        let id = UUID()
        let items = lines.enumerated().compactMap { index, line in
            Catalog.item(id: line.itemID).map { item in
                OrderItem(orderId: id, line: index + 1, productId: item.id, name: item.name, size: line.variant?.size,
                          color: line.variant?.color, priceCents: sale.currentPriceCents(for: item), quantity: line.quantity)
            }
        }
        let totals = OrderTotals(subtotalCents: items.reduce(0) { $0 + $1.priceCents * $1.quantity }, promo: promo, delivery: request.delivery)
        guard totals.totalCents == request.expectedTotalCents else { throw OrderFailure.priceChanged(totalCents: totals.totalCents) }

        let order = Order(id: id, number: "FS-\(nextNumber)", status: .placed, subtotalCents: totals.subtotalCents,
                          shippingCents: totals.shippingCents, discountCents: totals.discountCents, totalCents: totals.totalCents,
                          promoCode: promo?.code, address: request.address, placedAt: now(), statusChangedAt: now(),
                          delivery: request.delivery, paymentLabel: request.paymentLabel, items: items)
        nextNumber += 1
        placed[user, default: []].insert((order, request.idempotencyKey), at: 0)
        bag.empty(userId: user)
        listeners.values.forEach { $0.yield() }
        return order
    }

    private func promoCode(_ code: String) throws -> PromoCode {
        switch code.trimmingCharacters(in: .whitespaces).uppercased() {
        case "WELCOME10": PromoCode(code: "WELCOME10", percentOff: 10)
        case "EXPIRED": throw OrderFailure.expiredPromoCode
        default: throw OrderFailure.invalidPromoCode
        }
    }

    func checkPromoCode(_ code: String) async throws -> PromoCode { try promoCode(code) }

    private func history(of order: Order) -> [OrderEvent] {
        let minutes = now().timeIntervalSince(order.placedAt) / 60
        return Self.schedule.filter { $0.1 <= minutes }.map {
            OrderEvent(status: $0.0, happenedAt: order.placedAt.addingTimeInterval($0.1 * 60))
        }
    }

    func orders() async throws -> [Order] {
        let user = try signedInUser()
        return (placed[user] ?? []).map { entry in
            let order = entry.order
            let latest = history(of: order).last
            return Order(id: order.id, number: order.number, status: latest?.status ?? .placed, subtotalCents: order.subtotalCents,
                         shippingCents: order.shippingCents, discountCents: order.discountCents, totalCents: order.totalCents,
                         promoCode: order.promoCode, address: order.address, placedAt: order.placedAt,
                         statusChangedAt: latest?.happenedAt ?? order.placedAt, delivery: order.delivery,
                         paymentLabel: order.paymentLabel, items: order.items)
        }
    }

    func events(of orderID: UUID) async throws -> [OrderEvent] {
        let user = try signedInUser()
        return placed[user]?.first { $0.order.id == orderID }.map { history(of: $0.order) } ?? []
    }

    /// Yields when an order is placed and every 20 seconds, when a status may have moved on.
    func changes() -> AsyncStream<Void> {
        let id = UUID()
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        listeners[id] = continuation
        let clock = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(20))
                continuation.yield()
            }
        }
        continuation.onTermination = { [weak self] _ in
            clock.cancel()
            Task { @MainActor in self?.listeners[id] = nil }
        }
        return stream
    }

    func submitReview(_ line: OrderLineID, rating: Int, text: String) async throws {
        guard let item = try await orders().first(where: { $0.id == line.orderID && $0.status == .delivered })?
            .items?.first(where: { $0.line == line.line }), let productID = item.productId else { throw OrderFailure.unavailable }
        guard reviewed.insert(line).inserted else { throw OrderFailure.alreadyReviewed }
        catalog.newReviews[productID, default: []].insert(
            ProductReview(id: UUID().uuidString, author: "You", rating: rating, text: text, date: now()), at: 0)
    }

    func reviewedLines() async throws -> Set<OrderLineID> { reviewed }
}

final class InMemoryAddressService: AddressService {
    private(set) var saved: [SavedAddress] = []
    var nextError: Error?

    init(saved: [SavedAddress] = []) {
        self.saved = saved
    }

    private func failIfNeeded() throws {
        if let error = nextError {
            nextError = nil
            throw error
        }
    }

    func addresses() async throws -> [SavedAddress] {
        try failIfNeeded()
        return saved.filter(\.isDefault) + saved.filter { !$0.isDefault }
    }

    func save(_ address: SavedAddress) async throws {
        try failIfNeeded()
        var address = address
        if saved.isEmpty { address.isDefault = true }
        if address.isDefault { for index in saved.indices { saved[index].isDefault = false } }
        if let index = saved.firstIndex(where: { $0.id == address.id }) {
            saved[index] = address
        } else {
            saved.insert(address, at: 0)
        }
    }

    func delete(id: UUID) async throws {
        try failIfNeeded()
        saved.removeAll { $0.id == id }
    }
}
