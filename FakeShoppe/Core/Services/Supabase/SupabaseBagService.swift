//
//  SupabaseBagService.swift
//  FakeShoppe
//

import Foundation
import Supabase

final class SupabaseBagService: BagService {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    private nonisolated struct BagRow: Codable, Sendable {
        let userId: String
        let productId: String
        let quantity: Int

        enum CodingKeys: String, CodingKey {
            case userId = "user_id", productId = "product_id", quantity
        }
    }

    private nonisolated struct WishlistRow: Codable, Sendable {
        let userId: String
        let productId: String

        enum CodingKeys: String, CodingKey {
            case userId = "user_id", productId = "product_id"
        }
    }

    func fetchBag(userId: String) async throws -> [CartLine] {
        let rows: [BagRow] = try await client.from("bag_items")
            .select("user_id, product_id, quantity")
            .eq("user_id", value: userId)
            .is("variant_id", value: nil)
            .order("updated_at", ascending: false)
            .execute()
            .value
        return rows.map { CartLine(itemID: $0.productId, quantity: $0.quantity) }
    }

    func setQuantity(_ quantity: Int, of itemID: String, userId: String) async throws {
        if quantity <= 0 {
            try await client.from("bag_items")
                .delete()
                .eq("user_id", value: userId)
                .eq("product_id", value: itemID)
                .is("variant_id", value: nil)
                .execute()
        } else {
            try await client.from("bag_items")
                .upsert(BagRow(userId: userId, productId: itemID, quantity: quantity),
                        onConflict: "user_id,product_id,variant_id")
                .execute()
        }
    }

    func fetchWishlist(userId: String) async throws -> [String] {
        let rows: [WishlistRow] = try await client.from("wishlist_items")
            .select("user_id, product_id")
            .eq("user_id", value: userId)
            .order("created_at", ascending: false)
            .execute()
            .value
        return rows.map(\.productId)
    }

    func setWishlisted(_ isWishlisted: Bool, itemID: String, userId: String) async throws {
        if isWishlisted {
            try await client.from("wishlist_items")
                .upsert(WishlistRow(userId: userId, productId: itemID),
                        onConflict: "user_id,product_id", ignoreDuplicates: true)
                .execute()
        } else {
            try await client.from("wishlist_items")
                .delete()
                .eq("user_id", value: userId)
                .eq("product_id", value: itemID)
                .execute()
        }
    }
}
