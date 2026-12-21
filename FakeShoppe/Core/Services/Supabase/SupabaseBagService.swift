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

    /// Ids of variants already looked up, so changing a quantity is one request.
    private var variantIDs: [String: UUID] = [:]

    private nonisolated struct BagRow: Encodable, Sendable {
        let userId: String
        let productId: String
        let variantId: UUID?
        let quantity: Int

        enum CodingKeys: String, CodingKey {
            case userId = "user_id", productId = "product_id", variantId = "variant_id", quantity
        }
    }

    private nonisolated struct FetchedRow: Decodable, Sendable {
        let productId: String
        let quantity: Int
        let variant: ItemVariant?

        enum CodingKeys: String, CodingKey {
            case productId = "product_id", quantity, variant = "product_variants"
        }
    }

    private nonisolated struct VariantRow: Decodable, Sendable { let id: UUID }

    /// The database's id for a size and colour. Throws if the product no longer comes in it.
    private func variantID(of itemID: String, _ variant: ItemVariant) async throws -> UUID {
        let key = CartLine.id(itemID: itemID, variant: variant)
        if let known = variantIDs[key] { return known }
        let row: VariantRow = try await client.from("product_variants")
            .select("id")
            .eq("product_id", value: itemID)
            .eq("size", value: variant.size)
            .eq("color", value: variant.color)
            .single()
            .execute()
            .value
        variantIDs[key] = row.id
        return row.id
    }

    private nonisolated struct WishlistRow: Codable, Sendable {
        let userId: String
        let productId: String

        enum CodingKeys: String, CodingKey {
            case userId = "user_id", productId = "product_id"
        }
    }

    func fetchBag(userId: String) async throws -> [CartLine] {
        let rows: [FetchedRow] = try await client.from("bag_items")
            .select("product_id, quantity, product_variants(size, color)")
            .eq("user_id", value: userId)
            .order("updated_at", ascending: false)
            .execute()
            .value
        return rows.map { CartLine(itemID: $0.productId, variant: $0.variant, quantity: $0.quantity) }
    }

    func setQuantity(_ quantity: Int, of itemID: String, variant: ItemVariant?, userId: String) async throws {
        var variantId: UUID?
        if let variant { variantId = try await variantID(of: itemID, variant) }
        if quantity <= 0 {
            let line = client.from("bag_items")
                .delete()
                .eq("user_id", value: userId)
                .eq("product_id", value: itemID)
            if let variantId {
                try await line.eq("variant_id", value: variantId).execute()
            } else {
                try await line.is("variant_id", value: nil).execute()
            }
        } else {
            try await client.from("bag_items")
                .upsert(BagRow(userId: userId, productId: itemID, variantId: variantId, quantity: quantity),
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
