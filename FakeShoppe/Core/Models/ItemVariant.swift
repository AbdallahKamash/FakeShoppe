//
//  ItemVariant.swift
//  FakeShoppe
//

import Foundation

/// The size and colour of a product someone chose.
nonisolated struct ItemVariant: Codable, Hashable, Sendable {
    let size: String
    let color: String

    /// "M · Navy", or just the colour for one-size products.
    var label: String { size == "One Size" ? color : "\(size) · \(color)" }
}

/// A variant and how many are left.
nonisolated struct VariantStock: Codable, Hashable, Sendable {
    let variant: ItemVariant
    let stock: Int
}
