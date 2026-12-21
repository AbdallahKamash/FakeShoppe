//
//  AccountExport.swift
//  FakeShoppe
//

import Foundation

/// Everything the shop keeps about a user, for them to take away.
nonisolated struct AccountExport: Codable, Equatable, Sendable {
    var exportedAt: Date
    var name: String
    var email: String
    var favoriteCategories: [String]
    var notifications: NotificationPreferences
    var orders: [Order]
    var addresses: [SavedAddress]
    var reviews: [OwnReview]
    var bag: [CartLine]
    var wishlist: [String]
    var recentlyViewed: [String]
    var recentSearches: [String]

    /// - Throws: if any part can't be loaded: a copy that silently misses something is worse than none.
    @MainActor
    static func make(profile: Profile, shop: ShopStore, services: ShopServices, now: Date = .now) async throws -> AccountExport {
        AccountExport(exportedAt: now, name: profile.name, email: profile.email, favoriteCategories: profile.favoriteCategories,
                      notifications: try await services.account.notificationPreferences(), orders: try await services.orders.orders(),
                      addresses: try await services.addresses.addresses(), reviews: try await services.account.ownReviews(),
                      bag: shop.cart, wishlist: shop.wishlist, recentlyViewed: shop.recentlyViewed, recentSearches: shop.recentSearches)
    }

    /// Writes a readable JSON file to share.
    func write(to directory: URL = .temporaryDirectory) throws -> URL {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        let url = directory.appending(path: "FakeShoppe data.json")
        try encoder.encode(self).write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }
}
