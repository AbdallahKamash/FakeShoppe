//
//  CartLine.swift
//  FakeShoppe
//

import Foundation

/// One product in the bag, in one size and colour, and how many of it.
nonisolated struct CartLine: Codable, Hashable, Identifiable, Sendable {
    let itemID: String
    /// nil for a line added before the product page let people choose.
    var variant: ItemVariant?
    var quantity: Int

    init(itemID: String, variant: ItemVariant? = nil, quantity: Int) {
        self.itemID = itemID
        self.variant = variant
        self.quantity = quantity
    }

    /// The same product in two sizes is two lines.
    var id: String { Self.id(itemID: itemID, variant: variant) }

    static func id(itemID: String, variant: ItemVariant?) -> String {
        guard let variant else { return itemID }
        return "\(itemID)|\(variant.size)|\(variant.color)"
    }
}
