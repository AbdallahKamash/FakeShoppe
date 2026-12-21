//
//  SupabaseAvatarService.swift
//  FakeShoppe
//

import Foundation
import Supabase

final class SupabaseAvatarService: AvatarService {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    private var bucket: StorageFileApi { client.storage.from("avatars") }

    func upload(_ jpeg: Data, forUser userId: String) async throws -> String {
        let path = Self.path(forUser: userId)
        try await bucket.upload(path, data: jpeg,
                                options: FileOptions(cacheControl: "60", contentType: "image/jpeg", upsert: true))
        return path
    }

    func download(path: String) async throws -> Data {
        try await bucket.download(path: path)
    }

    func removePhoto(forUser userId: String) async throws {
        try await bucket.remove(paths: [Self.path(forUser: userId)])
    }
}
