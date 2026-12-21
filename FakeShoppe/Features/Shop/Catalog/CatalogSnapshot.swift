//
//  CatalogSnapshot.swift
//  FakeShoppe
//

import Foundation

/// The products the stores can refer to, looked up by id. Today it holds the bundled
/// demo catalogue; a catalog service will load it from the backend.
nonisolated struct CatalogSnapshot: Sendable {
    let items: [Item]
    private let itemsByID: [String: Item]

    init(items: [Item]) {
        self.items = items
        itemsByID = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func item(id: String) -> Item? {
        itemsByID[id]
    }

    func contains(_ id: String) -> Bool {
        itemsByID[id] != nil
    }

    /// The bundled demo catalog.
    static let demo = CatalogSnapshot(items: Catalog.all)
}
