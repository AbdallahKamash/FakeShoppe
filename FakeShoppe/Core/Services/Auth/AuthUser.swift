//
//  AuthUser.swift
//  FakeShoppe
//

import Foundation

/// The signed-in account, as the app needs it. The service layer converts the
/// backend's user type into this, so features never see Supabase types.
nonisolated struct AuthUser: Equatable, Sendable {
    let id: String
    let email: String?
    let isEmailConfirmed: Bool
    /// The name given at sign-up (stored in the account's metadata).
    let name: String?
}
