//
//  SupabaseAccountService.swift
//  FakeShoppe
//

import Foundation
import os
import Supabase

final class SupabaseAccountService: AccountService {
    private let client: SupabaseClient

    private let defaults: UserDefaults

    init(client: SupabaseClient, defaults: UserDefaults = .standard) {
        self.client = client
        self.defaults = defaults
    }

    /// Whether the server answered that the table or function doesn't exist: a database
    /// that hasn't had its latest update yet, not a failure.
    nonisolated static func isNotDeployed(code: String?) -> Bool {
        ["PGRST205", "PGRST202", "42P01", "42883"].contains(code)
    }

    /// Runs `request`, or `fallback` while the server doesn't know the table or function.
    private func whenDeployed<Value>(_ request: () async throws -> Value, otherwise fallback: () throws -> Value) async throws -> Value {
        do {
            return try await request()
        } catch let error as PostgrestError where Self.isNotDeployed(code: error.code) {
            Logger.profile.notice("Not on the server yet: \(error.message, privacy: .public)")
            return try fallback()
        }
    }

    private func localKey() async throws -> String {
        "notificationPreferences.\(try await client.auth.session.user.id.uuidString)"
    }

    func notificationPreferences() async throws -> NotificationPreferences {
        let key = try await localKey()
        return try await whenDeployed {
            let rows: [NotificationPreferences] = try await client.from("notification_preferences")
                .select("order_updates, sale_alerts, back_in_stock").execute().value
            return rows.first ?? NotificationPreferences()
        } otherwise: {
            try defaults.data(forKey: key).map { try JSONDecoder().decode(NotificationPreferences.self, from: $0) } ?? NotificationPreferences()
        }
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
        let key = try await localKey()
        try await whenDeployed {
            _ = try await client.from("notification_preferences").upsert(Row(userId: userId, preferences: preferences)).execute()
        } otherwise: {
            defaults.set(try JSONEncoder().encode(preferences), forKey: key)
        }
    }

    func ownReviews() async throws -> [OwnReview] {
        try await whenDeployed { try await client.rpc("my_reviews").execute().value } otherwise: { [] }
    }

    private nonisolated struct Device: Encodable, Sendable {
        let deviceToken: String
        var sandbox: Bool?
        enum CodingKeys: String, CodingKey { case deviceToken = "device_token", sandbox }
    }

    func registerDevice(token: String, isSandbox: Bool) async throws {
        try await whenDeployed { _ = try await client.rpc("register_device", params: Device(deviceToken: token, sandbox: isSandbox)).execute() } otherwise: {}
    }

    func unregisterDevice(token: String) async throws {
        try await whenDeployed { _ = try await client.rpc("unregister_device", params: Device(deviceToken: token)).execute() } otherwise: {}
    }
}
