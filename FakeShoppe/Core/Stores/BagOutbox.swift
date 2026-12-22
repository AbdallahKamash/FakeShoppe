//
//  BagOutbox.swift
//  FakeShoppe
//

import Foundation

/// Bag and wishlist changes the server hasn't confirmed yet, oldest first. Knows how to put
/// them on top of the server's copy; `ShopStore` decides when to send them.
nonisolated struct BagOutbox: Hashable, Sendable {
    /// The state one line or one saved item should end up in. A newer change to the same
    /// thing replaces it, so sending one twice does no harm.
    enum Change: Codable, Hashable, Sendable {
        /// Quantity 0 removes the line.
        case line(CartLine)
        case saved(itemID: String, isSaved: Bool)

        var key: String {
            switch self {
            case .line(let line): "line|\(line.id)"
            case .saved(let itemID, _): "saved|\(itemID)"
            }
        }
    }

    private(set) var changes: [Change] = []

    var isEmpty: Bool { changes.isEmpty }
    var next: Change? { changes.first }

    mutating func queue(_ change: Change) {
        changes.removeAll { $0.key == change.key }
        changes.append(change)
    }

    /// Takes a sent change out, unless it was changed again meanwhile.
    mutating func remove(_ change: Change) {
        changes.removeAll { $0 == change }
    }

    /// Queues what adds a guest's bag and wishlist to the account's.
    mutating func queueMerge(cart: [CartLine], wishlist: [String], into remote: (cart: [CartLine], wishlist: [String]), maxQuantity: Int) {
        for line in cart.reversed() {
            let existing = remote.cart.first { $0.id == line.id }?.quantity ?? 0
            var merged = line
            merged.quantity = min(existing + line.quantity, maxQuantity)
            queue(.line(merged))
        }
        for itemID in wishlist.reversed() where !remote.wishlist.contains(itemID) {
            queue(.saved(itemID: itemID, isSaved: true))
        }
    }

    /// The server's copy with these changes put on top.
    func applied(to remote: (cart: [CartLine], wishlist: [String])) -> (cart: [CartLine], wishlist: [String]) {
        var (cart, wishlist) = remote
        for change in changes {
            switch change {
            case .line(let line):
                let index = cart.firstIndex { $0.id == line.id }
                if let index { cart.remove(at: index) }
                if line.quantity > 0 { cart.insert(line, at: index ?? 0) }
            case .saved(let itemID, let isSaved):
                let index = wishlist.firstIndex(of: itemID)
                if let index { wishlist.remove(at: index) }
                if isSaved { wishlist.insert(itemID, at: index ?? 0) }
            }
        }
        return (cart, wishlist)
    }
}

/// Saved as the plain list it has always been, so bags from older versions still open.
nonisolated extension BagOutbox: Codable {
    init(from decoder: any Decoder) throws { changes = try [Change](from: decoder) }
    func encode(to encoder: any Encoder) throws { try changes.encode(to: encoder) }
}
