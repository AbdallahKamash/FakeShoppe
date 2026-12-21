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
                                
                    Button("Next") { handleSubmit() }
                        .buttonStyle(.primary)
                        .isLoading(vm.isLoading)
                
                    Button("Cancel") {
                        dismissKeyboard()
                        router.pop()
                    }
                    .buttonStyle(.tertiary)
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
            // Profiles can only be read after signing in, so the account is checked on the
            // password step. Greet by name only if this device last signed in with this email.
            let saved = authManager.storedProfile
            await authManager.signOut()
            authManager.clearProfile()
            if let saved, saved.email.caseInsensitiveCompare(vm.email) == .orderedSame {
                authManager.currentProfile = Profile(id: "", name: saved.name, email: vm.email, image: nil, firstTime: saved.firstTime, verified: saved.verified)
            } else {
                authManager.currentProfile = Profile(id: "", name: "", email: vm.email, image: nil, firstTime: true, verified: false)
            }
            router.push(.password)
        }
    }
    
    private func dismissKeyboard() {
        focusedField = nil
    }
}

#Preview {
    LoginView().previewEnvironment()
}
