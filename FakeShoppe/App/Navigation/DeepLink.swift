//
//  DeepLink.swift
//  FakeShoppe
//

import Foundation

/// The email links Supabase sends back into the app.
enum DeepLink: Equatable {
    /// `FakeShoppe://recovery…` from a password-reset email.
    case passwordRecovery
    /// `FakeShoppe://signup…` from a confirm-your-email message.
    case signupConfirmation

    static let scheme = "fakeshoppe"

    /// Where Supabase sends the user after the email link. Lowercase to match the
    /// Redirect URLs list in Supabase exactly; iOS opens the app whatever the case.
    static let signupRedirect = URL(string: "fakeshoppe://signup")!
    static let recoveryRedirect = URL(string: "fakeshoppe://recovery")!

    /// Parses a URL opened by the app. URL schemes are case-insensitive and
    /// `URL.scheme` keeps the case it was written in (the app registers
    /// `FakeShoppe`), so both scheme and host are compared lowercased.
    init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme else { return nil }
        switch url.host?.lowercased() {
        case "recovery": self = .passwordRecovery
        case "signup": self = .signupConfirmation
        default: return nil
        }
    }
}
