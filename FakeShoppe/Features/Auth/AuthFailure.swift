//
//  AuthFailure.swift
//  FakeShoppe
//

import SwiftUI
import Supabase

/// Sign-in and sign-up errors the screens show differently, matched on Supabase's error codes.
enum AuthFailure: Error, Equatable, LocalizedError {
    case wrongCredentials
    case emailNotConfirmed
    case emailInUse
    /// A confirmation code that is wrong or has expired (Supabase reports both as expired).
    case invalidCode
    case weakPassword
    case tooManyRequests
    case other(String)

    init(_ error: Error) {
        if let failure = error as? AuthFailure { self = failure; return }
        guard let authError = error as? AuthError else {
            self = .other(error.localizedDescription)
            return
        }
        switch authError.errorCode {
        case .invalidCredentials: self = .wrongCredentials
        case .emailNotConfirmed: self = .emailNotConfirmed
        case .userAlreadyExists, .emailExists: self = .emailInUse
        case .otpExpired: self = .invalidCode
        case .weakPassword: self = .weakPassword
        case .overEmailSendRateLimit, .overRequestRateLimit: self = .tooManyRequests
        default: self = .other(authError.message)
        }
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
