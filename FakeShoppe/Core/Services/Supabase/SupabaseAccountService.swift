//
//  SupabaseAccountService.swift
//  FakeShoppe
//

import Foundation
import Supabase

final class SupabaseAccountService: AccountService {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func notificationPreferences() async throws -> NotificationPreferences {
        let rows: [NotificationPreferences] = try await client.from("notification_preferences")
            .select("order_updates, sale_alerts, back_in_stock").execute().value
        return rows.first ?? NotificationPreferences()
    }

    private nonisolated struct Row: Encodable, Sendable {
        let userId: UUID
        let preferences: NotificationPreferences
        enum CodingKeys: String, CodingKey { case userId = "user_id" }

        func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(userId, forKey: .userId)
            try preferences.encode(to: encoder)
        }
    }

    func save(_ preferences: NotificationPreferences) async throws {
        let userId = try await client.auth.session.user.id
        try await client.from("notification_preferences").upsert(Row(userId: userId, preferences: preferences)).execute()
    }

    func ownReviews() async throws -> [OwnReview] {
        try await client.rpc("my_reviews").execute().value
    }
}
