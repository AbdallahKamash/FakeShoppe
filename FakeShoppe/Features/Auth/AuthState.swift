//
//  AuthState.swift
//  FakeShoppe
//

import SwiftUI
import Supabase

enum AuthState: Equatable {
    case loading
    case authenticated(User)
    case unauthenticated
}
