//
//  Order+Display.swift
//  FakeShoppe
//

import Foundation

extension Order {
    var isPickup: Bool { delivery == .pickup }

    /// "Arrives Thu, 24 Dec", or what happened last.
    var statusDetail: String {
        let changed = statusChangedAt.formatted(date: .abbreviated, time: .omitted)
        switch status {
        case .delivered: return isPickup ? String(localized: "Picked up \(changed)") : String(localized: "Delivered \(changed)")
        case .cancelled: return String(localized: "Cancelled \(changed)")
        default: return (delivery ?? .standard).arrivalText(from: placedAt)
        }
    }

    /// The ordered products that are still in the catalog, once each.
    var products: [Item] {
        var seen = Set<String>()
        return (items ?? []).compactMap(\.productId).filter { seen.insert($0).inserted }.compactMap(Catalog.item(id:))
    }

    var unitCount: Int { (items ?? []).reduce(0) { $0 + $1.quantity } }
}

extension OrderItem {
    var variant: ItemVariant? {
        guard let size, let color else { return nil }
        return ItemVariant(size: size, color: color)
    }
}
