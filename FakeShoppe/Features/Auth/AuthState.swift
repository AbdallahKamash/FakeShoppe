//
//  AuthState.swift
//  FakeShoppe
//

import SwiftUI
import Supabase

nonisolated enum AuthState: Equatable, Sendable {
    case loading
    case authenticated(User)
    case unauthenticated
}
