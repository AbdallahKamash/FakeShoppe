//
//  InMemoryAvatarService.swift
//  FakeShoppe
//

import Foundation

/// An `AvatarService` backed by a dictionary, for previews, demo launches and tests.
final class InMemoryAvatarService: AvatarService {
    private(set) var files: [String: Data] = [:]
    private(set) var downloads = 0
    /// Thrown by the next call when set, then cleared.
    var nextError: Error?

    private func failIfNeeded() throws {
        if let error = nextError {
            nextError = nil
            throw error
        }
    }

    func upload(_ jpeg: Data, forUser userId: String) async throws -> String {
        try failIfNeeded()
        let path = Self.path(forUser: userId)
        files[path] = jpeg
        return path
    }

    func removePhoto(forUser userId: String) async throws {
        try failIfNeeded()
        files[Self.path(forUser: userId)] = nil
    }

    func download(path: String) async throws -> Data {
        try failIfNeeded()
        downloads += 1
        guard let data = files[path] else { throw URLError(.fileDoesNotExist) }
        return data
    }
}
