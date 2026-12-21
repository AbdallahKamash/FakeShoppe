//
//  CartLine.swift
//  FakeShoppe
//

import Foundation
import Observation

/// One product in the cart and how many of it.
struct CartLine: Codable, Hashable, Identifiable {
    let itemID: String
    var quantity: Int

    var id: String { itemID }
}
