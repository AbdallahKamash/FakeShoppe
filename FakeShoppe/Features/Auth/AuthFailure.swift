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
    case other(String)

    /// Wraps any error; the live service maps backend errors first (`AuthFailure(supabase:)`).
    init(_ error: Error) {
        self = error as? AuthFailure ?? .other(error.localizedDescription)
    }

    var errorDescription: String? {
        switch self {
        case .wrongCredentials: "Incorrect email or password."
        case .emailNotConfirmed: "Please verify your email to continue."
        case .emailInUse: "Email already in use."
        case .invalidCode: "That code is wrong or has expired. Check the latest email, or send a new code."
        case .weakPassword: Validation.weakPasswordMessage
        case .tooManyRequests: "Too many attempts. Please wait a minute and try again."
        case .other(let message): message
        }
    }
}
