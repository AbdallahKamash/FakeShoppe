//
//  EventService.swift
//  FakeShoppe
//

import Foundation

/// How far a visit got. Names only: no product, no user, nothing typed.
nonisolated enum ShopEvent: String, Codable, CaseIterable, Sendable {
    case viewProduct = "view_product", addToBag = "add_to_bag", startCheckout = "start_checkout", placeOrder = "place_order"
}

/// Adds an anonymous event. Live: `SupabaseEventService`; fake: `InMemoryEventService`.
protocol EventService: AnyObject {
    func send(_ event: ShopEvent, visit: UUID) async throws
}

/// Counts each step once per visit, unless the user turned it off. Losing an event is fine;
/// the shopper never waits for one or hears about it.
final class EventLog {
    static let isOnKey = "sharesAnonymousUsage"

    private let service: any EventService
    private let defaults: UserDefaults
    /// Made up at launch and never stored, so visits can't be tied together.
    private let visit = UUID()
    private var sent: Set<ShopEvent> = []

    init(service: any EventService, defaults: UserDefaults = .standard) {
        self.service = service
        self.defaults = defaults
        defaults.register(defaults: [Self.isOnKey: true])
    }

    @discardableResult
    func record(_ event: ShopEvent) -> Task<Void, Never>? {
        guard defaults.bool(forKey: Self.isOnKey), sent.insert(event).inserted else { return nil }
        return Task { [service, visit] in try? await service.send(event, visit: visit) }
    }
}
