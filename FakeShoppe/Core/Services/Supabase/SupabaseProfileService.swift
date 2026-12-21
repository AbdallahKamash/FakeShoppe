//
//  SupabaseProfileService.swift
//  FakeShoppe
//

import Foundation
import Supabase

final class SupabaseProfileService: ProfileService {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func fetchProfile(id: String) async throws -> ProfileRow? {
        let response = try await client
            .from("profiles")
            .select("id, name, email, image, firstTime, verified")
            .eq("id", value: id)
            .execute()
        return try JSONDecoder().decode([ProfileRow].self, from: response.data).first
    }

    func updateProfile(id: String, _ changes: ProfileChanges) async throws {
        guard !changes.isEmpty else { return }
        try await client
            .from("profiles")
            .update(changes)
            .eq("id", value: id)
            .execute()
    }
}
