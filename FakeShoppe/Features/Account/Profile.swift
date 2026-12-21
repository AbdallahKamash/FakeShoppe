//
//  Profile.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import Foundation

nonisolated struct Profile: Codable, Hashable, Equatable, Sendable {
    let id: String
    let name: String
    let email: String
    /// The photo's path in the `avatars` bucket; the photo itself is `ProfileStore.image`.
    let avatarPath: String?
    let firstTime: Bool
    let verified: Bool
    /// Chosen in onboarding; puts "Picked for you" in order.
    var favoriteCategories: [String] = []
    var notificationsOptIn = false

    /// No profile loaded.
    static let empty = Profile(id: "", name: "", email: "", avatarPath: nil, firstTime: true, verified: false)
}

nonisolated extension Profile {
    private enum CodingKeys: String, CodingKey {
        case id, name, email, avatarPath, firstTime, verified, favoriteCategories, notificationsOptIn
    }

    /// Profiles saved by older versions have no preferences yet.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(id: try container.decode(String.self, forKey: .id),
                  name: try container.decode(String.self, forKey: .name),
                  email: try container.decode(String.self, forKey: .email),
                  avatarPath: try container.decodeIfPresent(String.self, forKey: .avatarPath),
                  firstTime: try container.decode(Bool.self, forKey: .firstTime),
                  verified: try container.decode(Bool.self, forKey: .verified),
                  favoriteCategories: try container.decodeIfPresent([String].self, forKey: .favoriteCategories) ?? [],
                  notificationsOptIn: try container.decodeIfPresent(Bool.self, forKey: .notificationsOptIn) ?? false)
    }
}

/// The first word of a full name, capitalised ("ada lovelace" → "Ada").
/// Splits on any whitespace, so tabs, newlines and repeated spaces are handled.
nonisolated func firstName(_ sentence: String) -> String {
    let words = sentence.split(whereSeparator: \.isWhitespace)
    guard let first = words.first else { return "" }
    return first.prefix(1).uppercased() + first.dropFirst()
}

/// The last word of a full name, capitalised ("ada lovelace" → "Lovelace").
nonisolated func lastName(_ sentence: String) -> String {
    let words = sentence.split(whereSeparator: \.isWhitespace)
    guard let last = words.last else { return "" }
    return last.prefix(1).uppercased() + last.dropFirst()
}
