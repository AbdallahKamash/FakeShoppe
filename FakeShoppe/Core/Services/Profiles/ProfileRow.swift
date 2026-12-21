//
//  ProfileRow.swift
//  FakeShoppe
//

import Foundation

/// A row of the `profiles` table. Booleans are real JSON booleans. The server creates
/// the row at sign-up and owns `email`, `verified` and `updated_at`.
nonisolated struct ProfileRow: Codable, Equatable, Sendable {
    let id: String
    var name: String
    var email: String
    /// The photo's path in the `avatars` bucket, or nil for no photo.
    var avatarPath: String?
    /// Deprecated: a base64 JPEG from before photos moved to Storage. Read only so
    /// `ProfileStore` can move it into the bucket, then cleared.
    var image: String?
    var firstTime: Bool
    var verified: Bool
    var favoriteCategories: [String] = []
    var notificationsOptIn = false
    /// When the row last changed, as the server wrote it. Used only to tell whether
    /// the cached photo is current, so it is kept as the server's text.
    var updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id, name, email, image, firstTime, verified
        case avatarPath = "avatar_path"
        case updatedAt = "updated_at"
        case favoriteCategories = "favorite_categories"
        case notificationsOptIn = "notifications_opt_in"
    }

    /// The columns the app reads.
    static let columns = "id, name, email, avatar_path, image, firstTime, verified, updated_at, favorite_categories, notifications_opt_in"
}

extension Profile {
    nonisolated init(_ row: ProfileRow) {
        self.init(id: row.id, name: row.name, email: row.email, avatarPath: row.avatarPath,
                  firstTime: row.firstTime, verified: row.verified,
                  favoriteCategories: row.favoriteCategories, notificationsOptIn: row.notificationsOptIn)
    }
}
