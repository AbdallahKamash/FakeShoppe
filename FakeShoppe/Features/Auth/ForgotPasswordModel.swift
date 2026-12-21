//
//  ForgotPasswordModel.swift
//  FakeShoppe
//

import Foundation

/// Sending (and re-sending) the password-reset email.
@MainActor
@Observable
final class ForgotPasswordModel {
    private(set) var state: ViewState<Void> = .idle

    /// - Returns: whether the email was sent.
    func sendReset(to email: String, using session: SessionStore) async -> Bool {
        guard !state.isLoading else { return false }
        state = .loading
        do {
            try await session.sendPasswordReset(to: email)
            state = .loaded(())
            return true
        } catch {
            state = .failed(AuthFailure(error).localizedDescription)
            return false
        }
    }
}
