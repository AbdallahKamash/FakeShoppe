//
//  Route.swift
//  FakeShoppe
//

import SwiftUI

enum Route: Hashable, Equatable {
    case start
    case login
    case createAccount
    case verifyEmail
    case password
    /// Carries the account's email, so the screen doesn't depend on whatever profile is loaded.
    case forgotPassword(email: String)
    case resetPassword
    case profile
    case homepage
    case welcome
    /// A product page, by item id.
    case product(id: String)
}
