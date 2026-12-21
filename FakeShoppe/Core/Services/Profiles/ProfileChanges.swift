//
//  ProfileChanges.swift
//  FakeShoppe
//

import Foundation

/// The fields to change on a profile. Only the fields that are set are sent, so
/// changing the name can never clear the photo. `email` and `verified` aren't
/// here: the server keeps them in step with the account, and clients can't write them.
nonisolated struct ProfileChanges: Encodable, Equatable, Sendable {
    var name: String?
    var firstTime: Bool?
    var avatarPath: String?
    var favoriteCategories: [String]?
    var notificationsOptIn: Bool?
    /// Sends `image: null`, removing a base64 photo once it has been moved to Storage.
    var clearsLegacyImage = false
    /// Sends `avatar_path: null`, after the photo is removed from Storage.
    var clearsAvatar = false

    var isEmpty: Bool {
        name == nil && firstTime == nil && avatarPath == nil && favoriteCategories == nil
            && notificationsOptIn == nil && !clearsLegacyImage && !clearsAvatar
    }

    enum CodingKeys: String, CodingKey {
        case name, firstTime, image
        case avatarPath = "avatar_path"
        case favoriteCategories = "favorite_categories"
        case notificationsOptIn = "notifications_opt_in"
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(name, forKey: .name)
        try container.encodeIfPresent(firstTime, forKey: .firstTime)
        try container.encodeIfPresent(favoriteCategories, forKey: .favoriteCategories)
        try container.encodeIfPresent(notificationsOptIn, forKey: .notificationsOptIn)
        if clearsAvatar {
            try container.encodeNil(forKey: .avatarPath)
        } else {
            try container.encodeIfPresent(avatarPath, forKey: .avatarPath)
        }
        if clearsLegacyImage {
            try container.encodeNil(forKey: .image)
        }
    }
}

extension Profile {
    /// This profile with `changes` applied, for updating the local copy after a save.
    nonisolated func applying(_ changes: ProfileChanges) -> Profile {
        Profile(id: id,
                name: changes.name ?? name,
                email: email,
                avatarPath: changes.clearsAvatar ? nil : (changes.avatarPath ?? avatarPath),
                firstTime: changes.firstTime ?? firstTime,
                verified: verified,
                favoriteCategories: changes.favoriteCategories ?? favoriteCategories,
                notificationsOptIn: changes.notificationsOptIn ?? notificationsOptIn)
    }
}
