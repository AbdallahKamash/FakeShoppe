//
//  AccountService.swift
//  FakeShoppe
//

import Foundation

/// What the user wants to hear about. Only their orders, unless they ask for more.
nonisolated struct NotificationPreferences: Codable, Hashable, Sendable {
    var orderUpdates = true
    var saleAlerts = false
    var backInStock = false

    enum CodingKeys: String, CodingKey {
        case orderUpdates = "order_updates", saleAlerts = "sale_alerts", backInStock = "back_in_stock"
    }
}

/// A review as its author sees it in their data.
nonisolated struct OwnReview: Codable, Hashable, Sendable {
    let productId: String
    let rating: Int
    let body: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey { case productId = "product_id", rating, body, createdAt = "created_at" }
}

/// Account data without a screen-wide store. Live: `SupabaseAccountService`; fake: `InMemoryAccountService`.
protocol AccountService: AnyObject {
    func notificationPreferences() async throws -> NotificationPreferences
    func save(_ preferences: NotificationPreferences) async throws
    func ownReviews() async throws -> [OwnReview]
    /// Order notifications go to this phone from now on, and no longer to who used it before.
    func registerDevice(token: String, isSandbox: Bool) async throws
    func unregisterDevice(token: String) async throws
}
