//
//  SupabaseEventService.swift
//  FakeShoppe
//

import Foundation
import Supabase

final class SupabaseEventService: EventService {
    private let client: SupabaseClient

    init(client: SupabaseClient) { self.client = client }

    private nonisolated struct Row: Encodable, Sendable {
        let name: ShopEvent
        let visit: UUID
    }

    func send(_ event: ShopEvent, visit: UUID) async throws {
        // Asks for nothing back: events can be added but not read.
        _ = try await client.from("shop_events").insert(Row(name: event, visit: visit), returning: .minimal).execute()
    }
}
