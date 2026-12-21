//
//  ResetPasswordModel.swift
//  FakeShoppe
//

import Foundation

/// Choosing a new password after a recovery link signed the user in.
/// Saving or cancelling both end that session, so the user signs in again.
@MainActor
@Observable
final class ResetPasswordModel {
    var newPassword = "" {
        didSet { clearError() }
    }
    var repeatPassword = "" {
        didSet { clearError() }
    }
    /// Written by the new-password field as the user types.
    var passwordError = ""
    private(set) var state: ViewState<Void> = .idle

    private func clearError() {
        if state.errorMessage != nil { state = .idle }
    }

    /// Why the passwords can't be saved yet, if they can't.
    func validationError() -> String? {
        if newPassword.isEmpty { return "Password can't be empty" }
        if !Validation.isStrongPassword(newPassword) { return Validation.weakPasswordMessage }
        if newPassword != repeatPassword { return "Passwords do not match" }
        return nil
    }

    /// Saves the new password, then signs out.
    /// - Returns: whether it was saved.
    func save(session: SessionStore, auth: AuthCoordinator) async -> Bool {
        guard !state.isLoading else { return false }
        if let message = validationError() {
            state = .failed(message)
            return false
        }
        state = .loading
        do {
            try await session.updatePassword(newPassword)
            await auth.signOut()
            state = .loaded(())
            return true
        } catch {
            state = .failed(AuthFailure(error).localizedDescription)
            return false
        }
    }

    /// Ends the recovery session without changing the password, so the next
    /// launch doesn't skip straight to the homepage.
    func cancel(using auth: AuthCoordinator) async {
        await auth.signOut()
    }
}
