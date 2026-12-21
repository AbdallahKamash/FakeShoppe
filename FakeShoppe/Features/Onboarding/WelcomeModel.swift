//
//  WelcomeModel.swift
//  FakeShoppe
//

import Foundation

/// Finishing the Welcome pages: marks the profile so they don't show again.
@MainActor
@Observable
final class WelcomeModel {
    private(set) var state: ViewState<Void> = .idle

    /// - Returns: whether the profile was updated.
    func finish(using profiles: ProfileStore) async -> Bool {
        guard !state.isLoading else { return false }
        state = .loading
        do {
            try await profiles.update(ProfileChanges(firstTime: false))
            state = .loaded(())
            return true
        } catch {
            state = .failed("There was a problem, try again.")
            return false
        }
    }
}
