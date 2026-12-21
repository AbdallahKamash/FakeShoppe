//
//  EmailLinkOutcome.swift
//  FakeShoppe
//

import Foundation

/// What opening an email link did, so the app can route and say so.
enum EmailLinkOutcome: Equatable {
    /// A password-reset link signed the user in; Reset Password comes next.
    case passwordRecovery
    /// A confirmation link signed the user in. `profileSaved` is false if the
    /// profile couldn't be updated afterwards (the email is still confirmed).
    case emailConfirmed(firstTime: Bool, profileSaved: Bool)
    /// The link didn't sign in: invalid, expired, or opened on another device.
    case linkFailed(DeepLink)
}
