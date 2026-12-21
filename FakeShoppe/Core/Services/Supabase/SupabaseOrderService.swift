//
//  SupabaseOrderService.swift
//  FakeShoppe
//

import Foundation
import Supabase
import os

final class SupabaseOrderService: OrderService {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    private nonisolated struct PlaceOrderParameters: Encodable, Sendable {
        let address: ShippingAddress
        let promo_code: String?
        let delivery: String
        let payment_label: String
        let expected_total_cents: Int
        let idempotency_key: UUID
    }

    /// Runs `request`, turning what can go wrong into an `OrderFailure`.
    private func mapped<Value>(_ request: () async throws -> Value) async throws -> Value {
        do {
            return try await request()
        } catch let error as PostgrestError {
            Logger.app.error("An order request was refused: \(error.message, privacy: .public)")
            throw OrderFailure(serverMessage: error.message)
        } catch is URLError {
            throw OrderFailure.offline
        }
    }

    func placeOrder(_ request: OrderRequest) async throws -> Order {
        try await mapped {
            try await client.rpc("place_order", params: PlaceOrderParameters(
                address: request.address, promo_code: request.promoCode, delivery: request.delivery.rawValue,
                payment_label: request.paymentLabel, expected_total_cents: request.expectedTotalCents,
                idempotency_key: request.idempotencyKey))
                .execute()
                .value
        }
    }

    func checkPromoCode(_ code: String) async throws -> PromoCode {
        let percent: Int = try await mapped {
            try await client.rpc("check_promo_code", params: ["code": code]).execute().value
        }
        return PromoCode(code: code.trimmingCharacters(in: .whitespaces).uppercased(), percentOff: percent)
    }

    func orders() async throws -> [Order] {
        try await client.from("orders")
            .select("*, order_items(*)")
            .order("placed_at", ascending: false)
            .execute()
            .value
    }

    func events(of orderID: UUID) async throws -> [OrderEvent] {
        try await client.from("order_events")
            .select("status, happened_at")
            .eq("order_id", value: orderID)
            .order("happened_at")
            .execute()
            .value
    }

    func changes() -> AsyncStream<Void> {
        let client = client
        return AsyncStream { continuation in
            let task = Task {
                // Row level security decides what is sent, so only the user's own orders arrive.
                let channel = client.channel("orders-\(UUID().uuidString)")
                let changes = channel.postgresChange(AnyAction.self, schema: "public", table: "orders")
                do {
                    try await channel.subscribeWithError()
                    for await _ in changes { continuation.yield() }
                } catch {
                    Logger.app.error("Live order updates failed: \(String(describing: error), privacy: .public)")
                }
                await client.removeChannel(channel)
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private nonisolated struct ReviewParameters: Encodable, Sendable {
        let order_id: UUID
        let order_line: Int
        let rating: Int
        let body: String
    }

    func submitReview(_ line: OrderLineID, rating: Int, text: String) async throws {
        _ = try await mapped {
            try await client.rpc("submit_review", params: ReviewParameters(
                order_id: line.orderID, order_line: line.line, rating: rating, body: text)).execute()
        }
    }

    func reviewedLines() async throws -> Set<OrderLineID> {
        struct Row: Decodable, Sendable {
            let orderId: UUID
            let orderLine: Int
            enum CodingKeys: String, CodingKey { case orderId = "order_id", orderLine = "order_line" }
        }
        let rows: [Row] = try await client.rpc("my_reviewed_lines").execute().value
        return Set(rows.map { OrderLineID(orderID: $0.orderId, line: $0.orderLine) })
    }
}

final class SupabaseAddressService: AddressService {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func addresses() async throws -> [SavedAddress] {
        try await client.from("addresses")
            .select()
            .order("is_default", ascending: false)
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    func save(_ address: SavedAddress) async throws {
        try await client.from("addresses").upsert(address).execute()
    }

    func delete(id: UUID) async throws {
        try await client.from("addresses").delete().eq("id", value: id).execute()
    }
}
