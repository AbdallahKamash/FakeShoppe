//
//  OrderTotalsTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@Suite("Order totals")
struct OrderTotalsTests {
    nonisolated struct ServerCase: Sendable {
        let price: Int, quantity: Int, promo: PromoCode?, delivery: DeliveryOption
        let subtotal: Int, discount: Int, shipping: Int
    }

    private nonisolated static let welcome = PromoCode(code: "WELCOME10", percentOff: 10)

    /// The same cases run through `place_order` in supabase/tests/checkout_test.sql.
    nonisolated static let serverCases = [
        ServerCase(price: 1999, quantity: 1, promo: nil, delivery: .standard, subtotal: 1999, discount: 0, shipping: 599),
        ServerCase(price: 7500, quantity: 1, promo: nil, delivery: .standard, subtotal: 7500, discount: 0, shipping: 0),
        ServerCase(price: 8000, quantity: 1, promo: welcome, delivery: .standard, subtotal: 8000, discount: 800, shipping: 599),
        ServerCase(price: 8333, quantity: 1, promo: welcome, delivery: .standard, subtotal: 8333, discount: 833, shipping: 0),
        ServerCase(price: 1005, quantity: 1, promo: welcome, delivery: .pickup, subtotal: 1005, discount: 101, shipping: 0),
        ServerCase(price: 4500, quantity: 3, promo: welcome, delivery: .express, subtotal: 13500, discount: 1350, shipping: 1499),
    ]

    @Test("Totals match the server's to the cent", arguments: serverCases)
    func matchesServer(_ c: ServerCase) {
        let totals = OrderTotals(subtotalCents: c.price * c.quantity, promo: c.promo, delivery: c.delivery)
        #expect(totals.subtotalCents == c.subtotal)
        #expect(totals.discountCents == c.discount)
        #expect(totals.shippingCents == c.shipping)
        #expect(totals.totalCents == c.subtotal - c.discount + c.shipping)
    }

    @Test("Free delivery counts what is spent after the discount")
    func freeShipping() {
        #expect(OrderTotals(subtotalCents: 6300).centsToFreeShipping == 1200)
        #expect(OrderTotals(subtotalCents: 7500).centsToFreeShipping == nil)
        #expect(OrderTotals(subtotalCents: 8000, promo: Self.welcome).centsToFreeShipping == 300)
    }

    @Test("Sale savings are what the list prices would have added")
    func saleSavings() {
        #expect(OrderTotals(subtotalCents: 4800, listTotalCents: 6000).saleSavingsCents == 1200)
    }
}

@Suite("Demo card")
struct DemoCardTests {
    @Test("Only published test numbers work", arguments: DemoCard.testNumbers)
    func testNumbers(_ number: String) {
        #expect(DemoCard(number: DemoCard.formatted(number)).problem == nil)
    }

    @Test("Other numbers are refused, even valid-looking ones", arguments: ["", "4242", "4242 4242 4242 4241", "4111 1111 1111 1111"])
    func refused(_ number: String) {
        #expect(DemoCard(number: number).problem != nil)
    }

    @Test("The order only remembers the last four digits")
    func label() {
        #expect(DemoCard(number: "4242 4242 4242 4242").label == "Demo card 4242")
    }
}
