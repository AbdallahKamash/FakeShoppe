//
//  ServerModelTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

/// Decodes responses captured from the local Supabase stack (FakeShoppeTests/Fixtures),
/// so the models are checked against what the server really sends.
@Suite("Server models")
struct ServerModelTests {
    private final class BundleToken {}

    private func fixture(_ name: String) throws -> Data {
        let url = try #require(Bundle(for: BundleToken.self).url(forResource: name, withExtension: "json"),
                               "\(name).json is missing from the test bundle")
        return try Data(contentsOf: url)
    }

    @Test("An order from place_order decodes, with its address and microsecond timestamps")
    func order() throws {
        let order = try ServerDate.decoder().decode(Order.self, from: fixture("order"))
        #expect(order.number.hasPrefix("FS-"))
        #expect(order.status == .placed)
        #expect(order.totalCents == order.subtotalCents - order.discountCents + order.shippingCents)
        #expect(order.promoCode == "WELCOME10")
        #expect(order.address?.country == "GB")
        #expect(order.address?.line2 == nil)
        #expect(order.placedAt.timeIntervalSince1970 > 1_700_000_000)
    }

    @Test("Order lines decode, keeping the name they were ordered under")
    func orderItems() throws {
        let items = try ServerDate.decoder().decode([OrderItem].self, from: fixture("order_items"))
        let item = try #require(items.first)
        #expect(item.line == 1)
        #expect(!item.name.isEmpty)
        #expect(item.size == nil)
        #expect(item.quantity == 1)
    }

    @Test("Prices decode, with and without a sale")
    func prices() throws {
        let prices = try ServerDate.decoder().decode([ProductPrice].self, from: fixture("product_prices"))
        let full = try #require(prices.first { $0.salePriceCents == nil })
        let sale = try #require(prices.first { $0.salePriceCents != nil })
        #expect(full.currentCents == full.priceCents)
        #expect(sale.currentCents < sale.priceCents)
        #expect(sale.saleEndsAt != nil)
    }

    @Test("Every status the database has decodes")
    func statuses() throws {
        for raw in ["placed", "packed", "shipped", "out_for_delivery", "delivered", "cancelled"] {
            #expect(Order.Status(rawValue: raw) != nil, "\(raw) doesn't decode")
        }
    }

    @Test("Timestamps decode with or without fractional seconds")
    func dates() {
        #expect(ServerDate.parse("2026-12-21T09:38:12.767441+00:00") != nil)
        #expect(ServerDate.parse("2026-12-21T09:38:12+00:00") != nil)
        #expect(ServerDate.parse("yesterday") == nil)
    }

    @Test("A shipping address encodes the keys place_order checks")
    func addressEncoding() throws {
        let address = ShippingAddress(name: "Ada", line1: "1 Way", city: "London", postcode: "N1", country: "GB")
        let object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(address)) as? [String: Any])
        #expect(Set(object.keys).isSuperset(of: ["name", "line1", "city", "postcode", "country"]))
    }
}
