//
//  SignInModel.swift
//  FakeShoppe
//

import Foundation

/// Signing in with email and password on one screen. Holds no UI: the screen
/// routes on the outcome and shows each error under its field.
@MainActor
@Observable
final class SignInModel {
    nonisolated enum Field: Hashable { case email, password }

    nonisolated enum Outcome: Equatable, Sendable {
        /// Signed in; `firstTime` users see onboarding before the Shop.
        case signedIn(firstTime: Bool)
        /// The email isn't confirmed yet; a fresh code was sent.
        case mustConfirmEmail
    }

    var email = ""
    var password = ""
    /// Shown under each field (the email field also writes its own format check here).
    var emailError = ""
    var passwordError = ""
    /// Problems that aren't about one field: no network, too many tries.
    private(set) var formError: String?
    private(set) var isLoading = false
    /// The field to focus after a failed attempt.
    private(set) var fieldToFix: Field?

    /// - Returns: the outcome, or nil if it failed (the errors say why).
    func signIn(using auth: AuthCoordinator) async -> Outcome? {
        guard !isLoading else { return nil }
        formError = nil
        fieldToFix = nil
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if !Validation.isValidEmail(email) {
            emailError = email.isEmpty ? String(localized: "Enter your email.") : Validation.invalidEmailMessage
            fieldToFix = .email
            return nil
        }
        if password.isEmpty {
            passwordError = String(localized: "Enter your password.")
            fieldToFix = .password
            return nil
        }
        isLoading = true
        defer { isLoading = false }
        do {
            let profile = try await auth.signIn(email: email, password: password)
            return .signedIn(firstTime: profile.firstTime)
        } catch AuthFailure.emailNotConfirmed {
            do {
                try await auth.resendConfirmation(to: email)
                return .mustConfirmEmail
            } catch {
                formError = AppError(error, log: .auth).message
                return nil
            }
        } catch AuthFailure.wrongCredentials {
            // Keep the email; clear the password so it can be typed again.
            password = ""
            passwordError = AuthFailure.wrongCredentials.localizedDescription
            fieldToFix = .password
            return nil
        } catch {
            formError = AppError(error, log: .auth).message
            return nil
        }
    }
}
