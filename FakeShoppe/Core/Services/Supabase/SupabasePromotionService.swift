//
//  SupabasePromotionService.swift
//  FakeShoppe
//

import Foundation
import Supabase

final class SupabasePromotionService: PromotionService {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    private nonisolated struct Row: Decodable, Sendable {
        let endsAt: Date
        enum CodingKeys: String, CodingKey { case endsAt = "ends_at" }
    }

    func flashSaleEnd() async throws -> Date? {
        let rows: [Row] = try await client.from("promotions")
            .select("ends_at")
            .eq("slug", value: "flash-sale")
            .limit(1)
            .execute()
            .value
        return rows.first?.endsAt
    }
}
