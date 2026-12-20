//
//  CreateAccountView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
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

    func validateFields() -> Bool {
        resetErrors()

        if name.isEmpty || email.isEmpty || password.isEmpty {
            generalError = "Please fill in all fields."
            return false
        }

        if !emailError.isEmpty {
            generalError = emailError
            return false
        }

        if !passwordError.isEmpty {
            generalError = passwordError
            return false
        }

        return true
    }
}

struct CreateAccountView: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var authManager: AuthManager
    
    @StateObject private var vm = CreateAccountViewModel()
    
    @FocusState private var focusedField: Field?
    
    enum Field: Hashable {
        case name, email, password
    }
    
    var body: some View {
            ZStack(alignment: .top) {
                BackgroundIslands(count: 3)
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        HStack {
                            Text("Create \nAccount")
                                .font(.raleway(50).bold())
                            Spacer()
                            ImagePickerWithCrop(finalImage: $vm.profileImage)
                        }
                        VStack(spacing: 15) {
                            RoundedTextField(
                                fieldText: $vm.name,
                                hintText: "Name",
                                type: .normal,
                                contentType: .name,
                                errorText: $vm.generalError,
                                focusedField: $focusedField,
                                field: .name
                            )
                            .submitLabel(.next)
                            .onSubmit { focusedField = .email }
                            
                            RoundedTextField(
                                fieldText: $vm.email,
                                hintText: "Email",
                                type: .email,
                                errorText: $vm.emailError,
                                focusedField: $focusedField,
                                field: .email
                            )
                            .submitLabel(.next)
                            .onChange(of: vm.email) { _, _ in
                                vm.resetErrors()
                            }
                            .onSubmit { focusedField = .password }
                            
                            RoundedTextField(
                                fieldText: $vm.password,
                                hintText: "Password",
                                type: .password,
                                errorText: $vm.passwordError,
                                focusedField: $focusedField,
                                field: .password
                            )
                            .submitLabel(.done)
                            .onSubmit { submit() }
                        }
                        LongButton(text: "Done", fill: true, action: submit)
                            .disabled(vm.isLoading)
                        LongButton(text: "Cancel", fill: false) {
                            router.pop()
                        }
                        .disabled(vm.isLoading)
                    }
                    .padding(.horizontal)
                }
                .scrollIndicators(.hidden)
                .defaultScrollAnchor(.bottom)
                .scrollDismissesKeyboard(.interactively)
            if vm.isLoading {
                ProgressInWorkView(val: vm.isLoading)
            }
        }
    }
        private func submit() {
        Task {
            vm.resetErrors()
            if vm.name.isEmpty { focusedField = .name; ToastManager.shared.showToast(message: "Name is required", type: .error); return }
            if vm.email.isEmpty || !vm.emailError.isEmpty { focusedField = .email; ToastManager.shared.showToast(message: vm.email.isEmpty ? "Email is required" : vm.emailError, type: .error); return }
            if vm.password.isEmpty || !vm.passwordError.isEmpty { focusedField = .password; ToastManager.shared.showToast(message: vm.password.isEmpty ? "Password is required" : vm.passwordError, type: .error); return }
            
            UIApplication.shared.closeKeyboard()
            vm.isLoading = true
            vm.showLogin = false
            
            let lookup = await authManager.checkIfEmailExists(vm.email)
            if lookup == .failed {
                vm.isLoading = false
                ToastManager.shared.showToast(message: "Couldn't reach the server. Check your connection and try again.", type: .error)
                return
            }
            if lookup == .exists {
                vm.generalError = "Email already in use."
                vm.showLogin = true
                focusedField = .email
                vm.isLoading = false
                ToastManager.shared.showToast(message: vm.generalError, type: .error)
                return
            }
            
            do {
                try await authManager.signUp(
                    email: vm.email,
                    password: vm.password,
                    name: vm.name,
                    image: imageToBase64String(vm.profileImage)
                )
            } catch {
                vm.generalError = error.localizedDescription
                if vm.generalError == "Password should be at least 8 characters. Password should contain at least one character of each: abcdefghijklmnopqrstuvwxyz, ABCDEFGHIJKLMNOPQRSTUVWXYZ, 0123456789, !@#$%^&*()_+-=[]{};':\"|<>?,./`~."
                {
                    vm.generalError = "Password must be 8+ characters, include upper/lowercase letters, a number, and a special character."
                }
                vm.isLoading = false
                ToastManager.shared.showToast(message: vm.generalError, type: .error)
                return
            }
            
            if case .authenticated = authManager.authState {
                ToastManager.shared.showToast(message: "Account created successfully", type: .success)
                router.backHomeThen(.verifyEmail)
            }
            
            vm.isLoading = false
        }
    }
    
    private func firstNonEmptyError() -> String? {
        [vm.generalError, vm.emailError, vm.passwordError].first(where: { !$0.isEmpty })
    }
}

#Preview {
    CreateAccountView()
}
