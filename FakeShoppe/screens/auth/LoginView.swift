//
//  LoginView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//
import SwiftUI
import Combine

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var email: String = ""
    @Published var errorText: String = ""
    @Published var isLoading: Bool = false
    
    private static let emailRegex = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
    private static let invalidEmailMessage = "Please enter a valid email address."
    private static let emptyEmailMessage = "Email is required."
    private static let notFoundMessage = "No account found with this email."
    
    func resetError() {
        errorText = ""
    }
    
    func validateEmail() -> Bool {
        resetError()
        
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorText = Self.emptyEmailMessage
            return false
        }
        
        let isValid = NSPredicate(format: "SELF MATCHES %@", Self.emailRegex).evaluate(with: email)
        guard isValid else {
            errorText = Self.invalidEmailMessage
            return false
        }
        
        return true
    }
    
    func setNotFoundError() {
        errorText = Self.notFoundMessage
    }
}

private enum LoginField: Hashable {
    case email
}

struct LoginView: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.bgNamespace) private var bgNamespace
    
    @StateObject private var vm = LoginViewModel()
    @FocusState private var focusedField: LoginField?
    
    var body: some View {
        ZStack(alignment: .top) {
            BackgroundIslands(count: 3)
            
            // A scroll view keeps the fields reachable above the keyboard;
            // the bottom anchor keeps the form at the bottom when it fits.
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Login")
                        .font(.raleway(50).bold())
                    Text("Welcome Back!")
                        .font(.nunitoSans(19).weight(.light))
                        .padding(.top, 4)
                
                    RoundedTextField(
                        fieldText: $vm.email,
                        hintText: "Email",
                        type: .email,
                        errorText: .constant(""),
                        focusedField: $focusedField,
                        field: .email
                    )
                    .submitLabel(.go)
                    .onSubmit(handleSubmit)
                    .onChange(of: vm.email) { _, _ in vm.resetError() }
                                
                    LongButton(text: "Next", fill: true) { handleSubmit() }
                        .disabled(vm.isLoading)
                
                    LongButton(text: "Cancel", fill: false) {
                        dismissKeyboard()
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
        .contentShape(Rectangle())
        .onTapGesture {
            dismissKeyboard()
        }
        .onAppear { focusedField = .email }
    }
    
    private func handleSubmit() {
        dismissKeyboard()
        guard vm.validateEmail() else {
            focusedField = .email
            ToastManager.shared.showToast(message: vm.errorText, type: .error)
            return
        }
        
        Task { @MainActor in
            vm.isLoading = true
            let lookup = await authManager.checkIfEmailExists(vm.email)
            
            if lookup == .failed {
                ToastManager.shared.showToast(message: "Couldn't reach the server. Check your connection and try again.", type: .error)
            } else if lookup == .exists {
                await authManager.signOut()
                authManager.clearProfile()
                if let _ = await authManager.fetchProfileByEmail(vm.email) {
                    router.push(.password)
                } else {
                    vm.setNotFoundError()
                    focusedField = .email
                    ToastManager.shared.showToast(message: vm.errorText, type: .error)
                }
            } else {
                vm.setNotFoundError()
                focusedField = .email
                ToastManager.shared.showToast(message: vm.errorText, type: .error)
            }
            vm.isLoading = false
        }
    }
    
    private func dismissKeyboard() {
        focusedField = nil
    }
}

#Preview {
    LoginView()
}
