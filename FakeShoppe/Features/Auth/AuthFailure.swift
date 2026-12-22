//
//  AuthFailure.swift
//  FakeShoppe
//

import Foundation

/// Sign-in and sign-up errors the screens show differently.
nonisolated enum AuthFailure: Error, Equatable, LocalizedError {
    case wrongCredentials
    case emailNotConfirmed
    case emailInUse
    /// A confirmation code that is wrong or has expired (Supabase reports both as expired).
    case invalidCode
    case weakPassword
    case tooManyRequests
    /// The server no longer accepts the stored session: signed out elsewhere, or the account is gone.
    case sessionEnded
    case other(String)

    /// Wraps any error; the live service maps backend errors first (`AuthFailure(supabase:)`).
    init(_ error: Error) {
        self = error as? AuthFailure ?? .other(error.localizedDescription)
    }

    var errorDescription: String? {
        switch self {
        case .wrongCredentials: String(localized: "That email and password don't match. Check them and try again.")
        case .emailNotConfirmed: String(localized: "Confirm your email first. We've sent you a new code.")
        case .emailInUse: String(localized: "This email already has an account. Sign in instead?")
        case .invalidCode: String(localized: "That code is wrong or has expired. Check the latest email, or send a new code.")
        case .weakPassword: Validation.weakPasswordMessage
        case .tooManyRequests: String(localized: "Too many tries. Wait a minute, then try again.")
        case .sessionEnded: String(localized: "You've been signed out. Sign in again.")
        case .other(let message): message
        }
    }
}
