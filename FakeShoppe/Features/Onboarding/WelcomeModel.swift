//
//  WelcomeModel.swift
//  FakeShoppe
//

import Foundation

/// Onboarding (step 5.13): the categories someone likes and whether they want order
/// updates, saved together when they finish or skip. Finishing marks the profile so
/// onboarding doesn't show again.
@MainActor
@Observable
final class WelcomeModel {
    /// Picked categories, in the order they were picked.
    private(set) var favorites: [String] = []
    private(set) var state: ViewState<Void> = .idle

    func toggle(_ category: String) {
        if let index = favorites.firstIndex(of: category) {
            favorites.remove(at: index)
        } else {
            favorites.append(category)
        }
    }

    func isPicked(_ category: String) -> Bool { favorites.contains(category) }

    /// Saves the choices and marks onboarding as done.
    /// - Parameter notificationsOptIn: nil when the notifications step was skipped.
    /// - Returns: whether the profile was updated.
    func finish(notificationsOptIn: Bool? = nil, using profiles: ProfileStore) async -> Bool {
        guard !state.isLoading else { return false }
        state = .loading
        do {
            try await profiles.update(ProfileChanges(
                firstTime: false,
                favoriteCategories: favorites.isEmpty ? nil : favorites,
                notificationsOptIn: notificationsOptIn))
            state = .loaded(())
            return true
        } catch {
            state = .failed(AppError(error, log: .profile).message)
            return false
        }
    }
}
