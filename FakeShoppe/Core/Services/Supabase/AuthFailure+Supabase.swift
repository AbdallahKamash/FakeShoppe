//
//  AuthFailure+Supabase.swift
//  FakeShoppe
//

import Foundation
import Supabase

extension AuthFailure {
    /// Maps a Supabase auth error to the failure the screens show, by error code.
    nonisolated init(supabase error: Error) {
        if let failure = error as? AuthFailure { self = failure; return }
        guard let authError = error as? AuthError else {
            self.init(error)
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
}
