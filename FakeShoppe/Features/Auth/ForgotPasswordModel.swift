//
//  ForgotPasswordModel.swift
//  FakeShoppe
//

import Foundation

/// Sending (and re-sending) the password-reset email. The result never says
/// whether the email has an account.
@MainActor
@Observable
final class ForgotPasswordModel {
    var email = "" {
        didSet { if email != oldValue { sentTo = nil } }
    }
    /// Shown under the field; the field also writes its own format check here.
    var emailError = ""
    /// The address the link went to, once sent.
    private(set) var sentTo: String?
    private(set) var formError: String?
    private(set) var isLoading = false

    static let sentMessage = String(localized: "If an account exists for that email, we've sent a reset link.")

    /// - Returns: whether the email was sent.
    func send(using session: SessionStore) async -> Bool {
        guard !isLoading else { return false }
        formError = nil
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Validation.isValidEmail(email) else {
            emailError = email.isEmpty ? String(localized: "Enter your email.") : Validation.invalidEmailMessage
            return false
        }
        isLoading = true
        defer { isLoading = false }
        do {
            try await session.sendPasswordReset(to: email)
            sentTo = email
            return true
        } catch {
            formError = Self.message(for: AppError(error, log: .auth))
            return false
        }
    }

    /// Plain words for what went wrong; the server's own text is never shown.
    static func message(for error: AppError) -> String {
        switch error {
        case .auth(.tooManyRequests), .offline, .timedOut: error.message
        default: String(localized: "We couldn't send the email just now. Try again in a moment.")
        }
    }
}
