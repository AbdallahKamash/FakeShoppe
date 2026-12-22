//
//  BagOutboxTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@Suite("Bag outbox") struct BagOutboxTests {
    private func line(_ id: String, _ quantity: Int) -> CartLine { CartLine(itemID: id, quantity: quantity) }

    @Test("The last word on a line counts")
    func replaces() {
        var outbox = BagOutbox()
        outbox.queue(.line(line("a", 1)))
        outbox.queue(.saved(itemID: "a", isSaved: true))
        outbox.queue(.line(line("a", 3)))
        #expect(outbox.changes == [.saved(itemID: "a", isSaved: true), .line(line("a", 3))])
    }

    @Test("A change made while the old one was on its way stays")
    func keepsNewer() {
        var outbox = BagOutbox()
        outbox.queue(.line(line("a", 1)))
        let sent = outbox.next
        outbox.queue(.line(line("a", 2)))
        if let sent { outbox.remove(sent) }
        #expect(outbox.changes == [.line(line("a", 2))])
    }

    @Test("A guest's bag adds to the account's, up to the limit")
    func merges() {
        let remote = (cart: [line("a", 9), line("b", 1)], wishlist: ["x"])
        var outbox = BagOutbox()
        outbox.queueMerge(cart: [line("a", 4), line("c", 1)], wishlist: ["x", "y"], into: remote, maxQuantity: 10)
        let merged = outbox.applied(to: remote)
        #expect(merged.cart == [line("c", 1), line("a", 10), line("b", 1)])
        #expect(merged.wishlist == ["y", "x"])
    }

    @Test("It is saved as a plain list, like older versions did")
    func format() throws {
        let changes: [BagOutbox.Change] = [.line(line("a", 2)), .saved(itemID: "b", isSaved: false)]
        let old = try JSONEncoder().encode(changes)
        let outbox = try JSONDecoder().decode(BagOutbox.self, from: old)
        #expect(outbox.changes == changes)
        #expect(try JSONDecoder().decode([BagOutbox.Change].self, from: JSONEncoder().encode(outbox)) == changes)
    }
}
