//
//  ShippingAddress.swift
//  FakeShoppe
//

import Foundation

/// The address sent to `place_order`; it checks that every field but `line2` is filled in.
nonisolated struct ShippingAddress: Codable, Hashable, Sendable {
    var name: String
    var line1: String
    var line2: String?
    var city: String
    var postcode: String
    /// ISO 3166-1 alpha-2, e.g. "GB".
    var country: String
}
