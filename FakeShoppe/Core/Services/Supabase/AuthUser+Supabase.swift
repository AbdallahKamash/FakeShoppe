//
//  AuthUser+Supabase.swift
//  FakeShoppe
//

import Foundation
import Supabase

extension AuthUser {
    nonisolated init(_ user: User) {
        self.init(id: user.id.uuidString,
                  email: user.email,
                  isEmailConfirmed: user.emailConfirmedAt != nil,
                  name: user.userMetadata["name"]?.stringValue)
    }
}
