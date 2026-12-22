//
//  ResetPasswordModel.swift
//  FakeShoppe
//

import Foundation

/// Choosing a new password after a recovery link signed the user in. Saving keeps
/// them signed in; cancelling ends that session.
@MainActor
@Observable
final class ResetPasswordModel {
    nonisolated enum Field: Hashable { case password, repeatPassword }

    var newPassword = "" {
        didSet { formError = nil }
    }
    var repeatPassword = "" {
        didSet {
            formError = nil
            if passwordsMatch { repeatError = "" }
        }
    }
    /// Shown under each field; the new-password field also writes its own check here.
    var passwordError = ""
    var repeatError = ""
    private(set) var formError: String?
    private(set) var isLoading = false
    private(set) var fieldToFix: Field?

    var passwordsMatch: Bool { !repeatPassword.isEmpty && newPassword == repeatPassword }

    /// Saves the new password and loads the profile.
    /// - Returns: whether it's the user's first time, or nil if it failed.
    func save(using auth: AuthCoordinator) async -> Bool? {
        guard !isLoading else { return nil }
        formError = nil
        fieldToFix = nil
        if newPassword.isEmpty || !Validation.isStrongPassword(newPassword) {
            passwordError = newPassword.isEmpty ? String(localized: "Choose a password.") : Validation.weakPasswordMessage
            fieldToFix = .password
            return nil
        }
        guard passwordsMatch else {
            repeatError = repeatPassword.isEmpty ? String(localized: "Type the password again.") : String(localized: "These passwords don't match.")
            fieldToFix = .repeatPassword
            return nil
        }
        isLoading = true
        defer { isLoading = false }
        do {
            return try await auth.setNewPassword(newPassword).firstTime
        } catch {
            formError = AppError(error, log: .auth).message
            return nil
        }
    }

    /// Ends the recovery session without changing the password, so the next
    /// launch doesn't skip straight to the Shop.
    func cancel(using auth: AuthCoordinator) async {
        await auth.signOut()
    }
}
