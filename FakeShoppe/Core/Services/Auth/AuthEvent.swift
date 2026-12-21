//
//  AuthEvent.swift
//  FakeShoppe
//

import Foundation

/// A change to the session, from the service's auth listener.
nonisolated struct AuthEvent: Equatable, Sendable {
    /// The signed-in user, or nil when signed out or the session has expired.
    let user: AuthUser?
    /// True when a password-recovery link signed the user in.
    let isPasswordRecovery: Bool
}
