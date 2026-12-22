//
//  Validation.swift
//  FakeShoppe
//

import Foundation

/// Input rules shared by the auth screens, kept free of UI so they can be unit tested.
nonisolated enum Validation {
    static let weakPasswordMessage = String(localized: "Your password needs 8+ characters, upper and lower case, a number and a symbol.")
    static let invalidEmailMessage = String(localized: "Enter a full email, like name@example.com.")

    // Computed: Regex isn't Sendable, and a literal is built at compile time anyway.
    private static var emailRegex: Regex<Substring> { #/[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/# }

    /// One part of the sign-up strength rule, which matches Supabase's password
    /// policy (`supabase/config.jsonc`: 8+ characters, lower and upper case, digits, symbols).
    enum PasswordRule: CaseIterable, Sendable {
        case length, mixedCase, digit, symbol

        /// Short, for the checklist under the field.
        var label: String {
            switch self {
            case .length: String(localized: "8+ characters")
            case .mixedCase: String(localized: "Upper and lower case")
            case .digit: String(localized: "A number")
            case .symbol: String(localized: "A symbol")
            }
        }

        func isMet(by password: String) -> Bool {
            switch self {
            case .length: password.count >= 8
            case .mixedCase: password.range(of: "[A-Z]", options: .regularExpression) != nil
                && password.range(of: "[a-z]", options: .regularExpression) != nil
            case .digit: password.range(of: "[0-9]", options: .regularExpression) != nil
            case .symbol: password.range(of: "[^A-Za-z0-9]", options: .regularExpression) != nil
            }
        }
    }

    /// The rules `password` doesn't meet yet, in checklist order.
    static func unmetRules(_ password: String) -> [PasswordRule] {
        PasswordRule.allCases.filter { !$0.isMet(by: password) }
    }

    static func isStrongPassword(_ password: String) -> Bool {
        unmetRules(password).isEmpty
    }

    static func isValidEmail(_ email: String) -> Bool {
        // wholeMatch requires the entire string to match (no trailing newline etc.).
        email.wholeMatch(of: emailRegex) != nil
    }
}
