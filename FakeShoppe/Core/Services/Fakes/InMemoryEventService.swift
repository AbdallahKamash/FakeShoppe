//
//  InMemoryEventService.swift
//  FakeShoppe
//

import Foundation

final class InMemoryEventService: EventService {
    private(set) var events: [(event: ShopEvent, visit: UUID)] = []

    func send(_ event: ShopEvent, visit: UUID) async throws { events.append((event, visit)) }
}
