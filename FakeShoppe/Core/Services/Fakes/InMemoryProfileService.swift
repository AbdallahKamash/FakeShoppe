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

    func fetchProfile(id: String) async throws -> ProfileRow? {
        try failIfNeeded()
        return rows[id]
    }

    func createProfile(_ row: ProfileRow) async throws {
        try failIfNeeded()
        if rows[row.id] == nil { rows[row.id] = row }
    }

    func updateProfile(id: String, _ changes: ProfileChanges) async throws {
        try failIfNeeded()
        guard !changes.isEmpty else { return }
        sentUpdates.append(try JSONEncoder().encode(changes))
        guard var row = rows[id] else { return }
        if let name = changes.name { row.name = name }
        if let image = changes.image { row.image = image }
        if let firstTime = changes.firstTime { row.firstTime = firstTime }
        if let verified = changes.verified { row.verified = verified }
        rows[id] = row
    }
}
