//
//  VariantTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Sizes and colours")
struct VariantTests {
    private let stock = [
        VariantStock(variant: ItemVariant(size: "S", color: "Navy"), stock: 3),
        VariantStock(variant: ItemVariant(size: "M", color: "Navy"), stock: 0),
        VariantStock(variant: ItemVariant(size: "M", color: "Black"), stock: 5),
    ]

    @Test("Nothing can be bought until both are chosen")
    func needsBoth() {
        var selection = VariantSelection(stock: stock)
        #expect(selection.variant == nil)
        #expect(selection.missing == "Choose a size and colour")
        selection.color = "Navy"
        #expect(selection.missing == "Choose a size")
        selection.size = "S"
        #expect(selection.variant == ItemVariant(size: "S", color: "Navy"))
        #expect(selection.missing == nil)
    }

    @Test("Sold-out and missing combinations are refused")
    func refusesSoldOut() {
        #expect(VariantSelection(stock: stock, size: "M", color: "Navy").variant == nil)
        #expect(VariantSelection(stock: stock, size: "S", color: "Black").variant == nil)
        let navy = VariantSelection(stock: stock, color: "Navy")
        #expect(navy.isAvailable(size: "S"))
        #expect(!navy.isAvailable(size: "M"))
    }

    @Test("A single option is chosen for the shopper")
    func oneOption() {
        let selection = VariantSelection(stock: [VariantStock(variant: ItemVariant(size: "One Size", color: "Tan"), stock: 1)])
        #expect(selection.variant?.label == "Tan")
        #expect(!selection.asksForSize && !selection.asksForColor)
    }

    @Test("Two sizes of a product are two lines, synced with their variant")
    func separateLines() async {
        let bag = InMemoryBagService()
        let store = ShopStore(bagService: bag, directory: .temporaryDirectory.appending(path: UUID().uuidString), legacyDefaults: nil)
        await store.connect(userId: "u")
        let small = ItemVariant(size: "S", color: "White"), medium = ItemVariant(size: "M", color: "White")
        store.addToCart("item1", variant: small)
        store.addToCart("item1", variant: medium)
        store.addToCart("item1", variant: medium)
        await store.waitForPushes()
        #expect(store.cart.count == 2)
        #expect(store.quantity(of: "item1") == 3)
        #expect(store.quantity(of: "item1", variant: medium) == 2)
        #expect(bag.bags["u"]?.count == 2)
        store.removeFromCart(CartLine.id(itemID: "item1", variant: small))
        await store.waitForPushes()
        #expect(bag.bags["u"]?.map(\.variant) == [medium])
    }

    @Test("Removing a line can be undone in place")
    func undo() {
        let store = ShopStore(directory: .temporaryDirectory.appending(path: UUID().uuidString), legacyDefaults: nil)
        ["item1", "item2", "item3"].forEach { store.addToCart($0) }
        let line = store.cart[1]
        store.removeFromCart(line.id)
        store.restore(line, at: 1)
        #expect(store.cart.map(\.itemID) == ["item3", "item2", "item1"])
    }

    @Test("A bag saved before sizes existed still loads")
    func oldFile() throws {
        let line = try JSONDecoder().decode(CartLine.self, from: Data(#"{"itemID":"item1","quantity":2}"#.utf8))
        #expect(line == CartLine(itemID: "item1", quantity: 2))
    }
}
