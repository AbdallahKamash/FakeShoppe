//
//  CreateAccountViewModel.swift
//  FakeShoppe
//

import SwiftUI

/// The Create Account form and its submission. Holds no UI: the screen focuses
/// `fieldToFix` and routes on the outcome.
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

    var name = ""
    var email = ""
    var password = ""
    var profileImage: UIImage?

    /// Written by the email and password fields as the user types.
    var emailError = ""
    var passwordError = ""

    private(set) var state: ViewState<Outcome> = .idle
    /// The field the user should fix after a failed submit.
    private(set) var fieldToFix: Field?

    func resetErrors() {
        emailError = ""
        passwordError = ""
        if state.errorMessage != nil { state = .idle }
    }

    /// The first field that stops the form from being sent, with its message.
    func firstProblem() -> (Field, String)? {
        if name.trimmingCharacters(in: .whitespaces).isEmpty { return (.name, "Name is required") }
        if email.isEmpty { return (.email, "Email is required") }
        if !Validation.isValidEmail(email) { return (.email, Validation.invalidEmailMessage) }
        if password.isEmpty { return (.password, "Password is required") }
        if !Validation.isStrongPassword(password) { return (.password, Validation.weakPasswordMessage) }
        return nil
    }

    /// Checks the form, then creates the account.
    /// - Returns: the outcome, or nil if it failed (`state` has the message and
    ///   `fieldToFix` the field to focus, if any).
    func submit(using auth: AuthCoordinator) async -> Outcome? {
        guard !state.isLoading else { return nil }
        fieldToFix = nil
        if let (field, message) = firstProblem() {
            fieldToFix = field
            state = .failed(message)
            return nil
        }
        state = .loading
        do {
            let signedIn = try await auth.signUp(email: email, password: password, name: name,
                                                 photo: AvatarImage.jpegData(from: profileImage))
            let outcome: Outcome = signedIn ? .signedIn : .mustConfirmEmail
            state = .loaded(outcome)
            return outcome
        } catch {
            let appError = AppError(error, log: .auth)
            if appError == .auth(.emailInUse) { fieldToFix = .email }
            state = .failed(appError.message)
            return nil
        }
    }
}
