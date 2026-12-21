//
//  InMemoryProfileService.swift
//  FakeShoppe
//

import Foundation

/// A `ProfileService` backed by a dictionary, for previews, demo launches and tests.
final class InMemoryProfileService: ProfileService {
    var rows: [String: ProfileRow]
    /// Thrown by the next call when set, then cleared.
    var nextError: Error?
    /// The JSON body each update would send, in order (to check what goes over the wire).
    private(set) var sentUpdates: [Data] = []

    init(rows: [ProfileRow] = []) {
        self.rows = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0) })
    }

    private func failIfNeeded() throws {
        if let error = nextError {
            nextError = nil
            throw error
        }
    }

    /// Does what the database triggers on `auth.users` do: creates the row for a new
    /// account, and keeps `email` and `verified` in step with the account after that.
    func mirror(_ user: AuthUser) {
        if var row = rows[user.id] {
            row.email = user.email ?? ""
            row.verified = user.isEmailConfirmed
            rows[user.id] = row
        } else {
            rows[user.id] = ProfileRow(id: user.id, name: user.name ?? "", email: user.email ?? "",
                                       avatarPath: nil, image: nil, firstTime: true,
                                       verified: user.isEmailConfirmed, updatedAt: nil)
        }
    }

    func fetchProfile(id: String) async throws -> ProfileRow? {
        try failIfNeeded()
        return rows[id]
    }

    func updateProfile(id: String, _ changes: ProfileChanges) async throws {
        try failIfNeeded()
        guard !changes.isEmpty else { return }
        sentUpdates.append(try JSONEncoder().encode(changes))
        guard var row = rows[id] else { return }
        if let name = changes.name { row.name = name }
        if let avatarPath = changes.avatarPath { row.avatarPath = avatarPath }
        if changes.clearsAvatar { row.avatarPath = nil }
        if changes.clearsLegacyImage { row.image = nil }
        row.updatedAt = Date.now.formatted(.iso8601) + "-\(sentUpdates.count)"
        if let firstTime = changes.firstTime { row.firstTime = firstTime }
        if let favorites = changes.favoriteCategories { row.favoriteCategories = favorites }
        if let optIn = changes.notificationsOptIn { row.notificationsOptIn = optIn }
        rows[id] = row
    }
}
