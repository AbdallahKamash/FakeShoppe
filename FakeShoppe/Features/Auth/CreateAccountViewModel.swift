//
//  CreateAccountViewModel.swift
//  FakeShoppe
//

import SwiftUI

/// The Create Account form and its submission. Holds no UI: the screen focuses
/// `fieldToFix` and routes on the outcome. Every error sits under its field, and
/// nothing typed is lost when the server says no.
@MainActor
@Observable
final class CreateAccountViewModel {
    enum Field: Hashable {
        case name, email, password
    }

    nonisolated enum Outcome: Equatable, Sendable {
        /// Signed in straight away (email confirmation is off).
        case signedIn
        /// The account exists but the email must be confirmed first.
        case mustConfirmEmail
    }

    var name = "" {
        didSet { if !name.trimmingCharacters(in: .whitespaces).isEmpty { nameError = "" } }
    }
    var email = ""
    var password = ""

    /// Shown under each field. The email and password fields also write their own checks here.
    var nameError = ""
    var emailError = ""
    var passwordError = ""
    /// A problem that isn't about one field: no network, too many tries.
    private(set) var formError: String?
    private(set) var isLoading = false
    /// The field the user should fix after a failed submit.
    private(set) var fieldToFix: Field?

    /// Puts each field's problem under it. Returns the first field to fix, or nil if the form is fine.
    func checkFields() -> Field? {
        nameError = name.trimmingCharacters(in: .whitespaces).isEmpty ? String(localized: "Enter your name.") : ""
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        emailError = trimmedEmail.isEmpty ? String(localized: "Enter your email.")
            : Validation.isValidEmail(trimmedEmail) ? "" : Validation.invalidEmailMessage
        passwordError = password.isEmpty ? String(localized: "Choose a password.")
            : Validation.isStrongPassword(password) ? "" : Validation.weakPasswordMessage
        if !nameError.isEmpty { return .name }
        if !emailError.isEmpty { return .email }
        if !passwordError.isEmpty { return .password }
        return nil
    }

    /// Checks the form, then creates the account.
    /// - Returns: the outcome, or nil if it failed (the errors say why).
    func submit(using auth: AuthCoordinator) async -> Outcome? {
        guard !isLoading else { return nil }
        formError = nil
        fieldToFix = checkFields()
        guard fieldToFix == nil else { return nil }
        isLoading = true
        defer { isLoading = false }
        do {
            let signedIn = try await auth.signUp(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password,
                name: name.trimmingCharacters(in: .whitespaces))
            return signedIn ? .signedIn : .mustConfirmEmail
        } catch {
            switch AppError(error, log: .auth) {
            case .auth(.emailInUse):
                emailError = AuthFailure.emailInUse.localizedDescription
                fieldToFix = .email
            case .auth(.weakPassword):
                passwordError = Validation.weakPasswordMessage
                fieldToFix = .password
            case let other:
                formError = other.message
            }
            return nil
        }
    }
}
