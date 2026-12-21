//
//  ShopCollection.swift
//  FakeShoppe
//

import Foundation

/// A curated set of products (`collections`), such as "New In".
nonisolated struct ShopCollection: Codable, Hashable, Identifiable, Sendable {
    let slug: String
    let title: String
    let subtitle: String
    let productIDs: [String]

    var id: String { slug }
}

/// A message for the Shop's promo card (`announcements`).
nonisolated struct Announcement: Codable, Hashable, Identifiable, Sendable {
    let slug: String
    let title: String
    let message: String
    let actionTitle: String
    /// Where the button goes, as an app link (`fakeshoppe://collection/new-in`).
    let link: URL?

    var id: String { slug }

    enum CodingKeys: String, CodingKey {
        case slug, title, message, link
        case actionTitle = "action_title"
    }
}
