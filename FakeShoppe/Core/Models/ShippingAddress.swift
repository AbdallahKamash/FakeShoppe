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

nonisolated extension ShippingAddress {
    static let empty = ShippingAddress(name: "", line1: "", line2: nil, city: "", postcode: "",
                                       country: Locale.current.region?.identifier ?? "US")

    /// Everything an order needs is filled in.
    var isComplete: Bool {
        [name, line1, city, postcode, country].allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    var countryName: String { Locale.current.localizedString(forRegionCode: country) ?? country }

    /// "1 Way, Flat 2, London N1 1AA, United Kingdom"
    var oneLine: String {
        [line1, line2, "\(city) \(postcode)", countryName].compactMap(\.self).filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

/// An address kept in the account (`addresses`).
nonisolated struct SavedAddress: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    var address: ShippingAddress
    var isDefault: Bool

    init(id: UUID = UUID(), address: ShippingAddress, isDefault: Bool = false) {
        self.id = id
        self.address = address
        self.isDefault = isDefault
    }

    private enum CodingKeys: String, CodingKey { case id, isDefault = "is_default" }

    /// The table keeps the address in columns of its own.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        isDefault = try container.decode(Bool.self, forKey: .isDefault)
        address = try ShippingAddress(from: decoder)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(isDefault, forKey: .isDefault)
        try address.encode(to: encoder)
    }
}
