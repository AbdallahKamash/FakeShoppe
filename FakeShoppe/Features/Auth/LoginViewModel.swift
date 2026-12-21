//
//  LoginViewModel.swift
//  FakeShoppe
//

import SwiftUI
import Combine

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var email: String = ""
    @Published var errorText: String = ""
    @Published var isLoading: Bool = false
    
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
