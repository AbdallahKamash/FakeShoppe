//
//  Item.swift
//  FakeShoppe
//

import Foundation

nonisolated struct Item: Codable, Identifiable, Hashable, Sendable {
    /// Stable identifier ("item1", "item2", ...). Decoded like the other fields,
    /// so an item keeps its identity across decodes and SwiftUI updates.
    let id: String
    let name: String
    let price: Double
    /// The product photo. nil until the licensed photos are uploaded; the image
    /// view then shows the category symbol.
    let imageUrl: URL?
    let category: String
}
