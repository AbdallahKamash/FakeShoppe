//
//  AuthState.swift
//  FakeShoppe
//

import Foundation

nonisolated enum AuthState: Equatable, Sendable {
    case loading
    case authenticated(AuthUser)
    case unauthenticated
}
