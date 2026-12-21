//
//  CreateAccountViewModel.swift
//  FakeShoppe
//

import SwiftUI

@MainActor
@Observable
final class CreateAccountViewModel {
    var name = ""
    var email = ""
    var password = ""

    var generalError = ""
    var emailError = ""
    var passwordError = ""
    var isLoading = false
    var profileImage: UIImage?
    var showLogin = false

    func resetErrors() {
        generalError = ""
        emailError = ""
        passwordError = ""
    }
}
