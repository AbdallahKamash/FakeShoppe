//
//  SignUpResult.swift
//  FakeShoppe
//

import Foundation

nonisolated struct SignUpResult: Equatable, Sendable {
    let user: AuthUser
    /// False when the email must be confirmed before there is a session.
    let isSignedIn: Bool
}
