//
//  AddressService.swift
//  FakeShoppe
//

import Foundation

/// The account's saved addresses. Live: `SupabaseAddressService`; fake: `InMemoryAddressService`.
protocol AddressService: AnyObject {
    /// The default first, then the newest.
    func addresses() async throws -> [SavedAddress]
    /// Adds the address, or replaces the one with its id. A new default clears the old one.
    func save(_ address: SavedAddress) async throws
    func delete(id: UUID) async throws
}
