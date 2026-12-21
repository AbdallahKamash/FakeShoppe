//
//  Validation.swift
//  FakeShoppe
//

import Foundation

/// Input rules shared by the auth screens, kept free of UI so they can be unit tested.
nonisolated enum Validation {
    static let weakPasswordMessage = "Password must be 8+ characters, include upper/lowercase letters, a number, and a special character."
    static let invalidEmailMessage = "Please enter a valid email address."

    // Computed: Regex isn't Sendable, and a literal is built at compile time anyway.
    private static var emailRegex: Regex<Substring> { #/[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/# }

    /// The sign-up strength rule: 8+ characters with an uppercase letter, a lowercase
    /// letter, a number and a special character. Matches Supabase's password policy.
    static func isStrongPassword(_ password: String) -> Bool {
        password.count >= 8
            && password.range(of: "[A-Z]", options: .regularExpression) != nil
            && password.range(of: "[a-z]", options: .regularExpression) != nil
            && password.range(of: "[0-9]", options: .regularExpression) != nil
            && password.range(of: "[^A-Za-z0-9]", options: .regularExpression) != nil
    }

    static func isValidEmail(_ email: String) -> Bool {
        // wholeMatch requires the entire string to match (no trailing newline etc.).
        email.wholeMatch(of: emailRegex) != nil
    }
}
