//
//  AvatarService.swift
//  FakeShoppe
//

import Foundation

/// Profile photos in the private `avatars` Storage bucket, one per user at
/// `<user id>/avatar.jpg`. Live: `SupabaseAvatarService`; fake: `InMemoryAvatarService`.
protocol AvatarService: AnyObject {
    /// Saves `jpeg` as the user's photo, replacing any earlier one.
    /// - Returns: the photo's path in the bucket, for `profiles.avatar_path`.
    func upload(_ jpeg: Data, forUser userId: String) async throws -> String
    /// The photo at `path`. Only its owner may read it.
    func download(path: String) async throws -> Data
    /// Deletes the user's photo, if there is one.
    func removePhoto(forUser userId: String) async throws
}

extension AvatarService {
    /// Where a user's photo lives. Lowercased: the database compares paths with
    /// `auth.uid()::text`, which is lowercase.
    nonisolated static func path(forUser userId: String) -> String {
        "\(userId.lowercased())/avatar.jpg"
    }
}
