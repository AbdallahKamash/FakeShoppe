//
//  ProfileService.swift
//  FakeShoppe
//

import Foundation

/// The `profiles` table. Live: `SupabaseProfileService`; fake: `InMemoryProfileService`.
protocol ProfileService: AnyObject {
    /// The whole row, photo included, or nil if the user has no row yet.
    func fetchProfile(id: String) async throws -> ProfileRow?
    /// Saves only the fields set in `changes`.
    func updateProfile(id: String, _ changes: ProfileChanges) async throws
}
