//
//  CreateAccountViewModel.swift
//  FakeShoppe
//

import SwiftUI
import Combine

@MainActor
final class CreateAccountViewModel: ObservableObject {
    @Published var name = ""
    @Published var email = ""
    @Published var password = ""

    @Published var generalError = ""
    @Published var emailError = ""
    @Published var passwordError = ""
    @Published var isLoading = false
    @Published var profileImage: UIImage?
    @Published var showLogin = false

    func resetErrors() {
        generalError = ""
        emailError = ""
        passwordError = ""
    }
}
