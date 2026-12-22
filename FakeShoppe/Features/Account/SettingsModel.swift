//
//  SettingsModel.swift
//  FakeShoppe
//

import Foundation
import os

/// Signing out and deleting the account from Settings. Both clear this device's
/// profile, bag and wishlist; the screen then closes and returns to Start.
@MainActor
@Observable
final class SettingsModel {
    private(set) var state: ViewState<Void> = .idle

    func signOut(auth: AuthCoordinator, shop: ShopStore) async {
        state = .loading
        await auth.signOut()
        shop.reset()
        state = .loaded(())
    }

    /// - Returns: whether the account was deleted.
    func deleteAccount(auth: AuthCoordinator, shop: ShopStore) async -> Bool {
        guard !state.isLoading else { return false }
        state = .loading
        do {
            try await auth.deleteAccount()
            shop.reset()
            state = .loaded(())
            return true
        } catch {
            Logger.auth.error("Deleting the account failed: \(String(describing: error), privacy: .public)")
            state = .failed(String(localized: "Something went wrong. Check your connection and try again."))
            return false
        }
    }

    /// Clears a shown error once the user has dismissed it.
    func dismissError() {
        if state.errorMessage != nil { state = .idle }
    }

    /// Whether the error alert is up; setting it to false dismisses the error.
    var isShowingError: Bool {
        get { state.errorMessage != nil }
        set { if !newValue { dismissError() } }
    }
}
