//
//  AddressesModel.swift
//  FakeShoppe
//

import Foundation
import Observation

@Observable
final class AddressesModel {
    private(set) var state: ViewState<[SavedAddress]> = .idle

    private let service: any AddressService

    init(service: any AddressService) {
        self.service = service
    }

    var addresses: [SavedAddress] { state.value ?? [] }

    func load() async {
        if state.value == nil { state = .loading }
        do {
            state = .loaded(try await service.addresses())
        } catch {
            if state.value == nil { state = .failed(AppError(error, log: .app).message) }
        }
    }

    /// - Throws: so the form stays open with what was typed.
    func save(_ address: SavedAddress) async throws {
        try await service.save(address)
        await load()
    }

    func makeDefault(_ address: SavedAddress) async throws {
        var address = address
        address.isDefault = true
        try await save(address)
    }

    /// Hides it at once, and brings it back if the server refuses.
    func delete(_ address: SavedAddress) async throws {
        let before = addresses
        state = .loaded(before.filter { $0.id != address.id })
        do {
            try await service.delete(id: address.id)
        } catch {
            state = .loaded(before)
            throw error
        }
    }
}
