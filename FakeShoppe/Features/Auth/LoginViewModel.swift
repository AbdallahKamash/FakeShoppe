//
//  LoginViewModel.swift
//  FakeShoppe
//

import SwiftUI

@MainActor
@Observable
final class LoginViewModel {
    var email: String = ""
    var errorText: String = ""
    var isLoading: Bool = false
    
    private static let emptyEmailMessage = "Email is required."
    
    func resetError() {
        errorText = ""
    }
    
    func validateEmail() -> Bool {
        resetError()
        
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorText = Self.emptyEmailMessage
            return false
        }
        
        guard Validation.isValidEmail(email) else {
            errorText = Validation.invalidEmailMessage
            return false
        }
        
        return true
    }

}
