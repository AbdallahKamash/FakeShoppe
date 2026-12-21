//
//  InMemoryAccountService.swift
//  FakeShoppe
//

import Foundation

final class InMemoryAccountService: AccountService {
    private(set) var preferences = NotificationPreferences()
    var reviews: [OwnReview] = []
    private(set) var devices: Set<String> = []
    /// Thrown by the next call when set, then cleared.
    var nextError: Error?

    private func failIfNeeded() throws {
        if let error = nextError {
            nextError = nil
            throw error
        }
    }

    func notificationPreferences() async throws -> NotificationPreferences {
        try failIfNeeded()
        return preferences
    }

    func save(_ preferences: NotificationPreferences) async throws {
        try failIfNeeded()
        self.preferences = preferences
    }

    func ownReviews() async throws -> [OwnReview] {
        try failIfNeeded()
        return reviews
    }

    func registerDevice(token: String, isSandbox: Bool) async throws {
        try failIfNeeded()
        devices.insert(token)
    }

    func unregisterDevice(token: String) async throws {
        try failIfNeeded()
        devices.remove(token)
    }
}
