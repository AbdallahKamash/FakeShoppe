//
//  ProfileRow.swift
//  FakeShoppe
//

import Foundation

/// A row of the `profiles` table. Booleans are real JSON booleans. The server creates
/// the row at sign-up and owns `email` and `verified`.
nonisolated struct ProfileRow: Codable, Equatable, Sendable {
    let id: String
    var name: String
    var email: String
    /// The photo as a base64 JPEG (until Phase 4 moves photos to Storage).
    var image: String?
    var firstTime: Bool
    var verified: Bool
}

extension ProfileRow {
    nonisolated init(_ profile: Profile) {
        self.init(id: profile.id, name: profile.name, email: profile.email,
                  image: profile.image, firstTime: profile.firstTime, verified: profile.verified)
    }
}

extension Profile {
    nonisolated init(_ row: ProfileRow) {
        self.init(id: row.id, name: row.name, email: row.email,
                  image: row.image, firstTime: row.firstTime, verified: row.verified)
    }
}
