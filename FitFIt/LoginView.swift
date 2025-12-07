//
//  LoginView.swift
//  FitFIt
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
            if let _ = bgNamespace {
                Color.clear.overlay(alignment: .top) {
                    Image("island-1").renderingMode(.template).resizable().frame(
                        width: 300, height: 124 * 3
                    ).foregroundStyle(Color.blueIce).offset(x: -100, y: -100)
                    Image("island-1").renderingMode(.template).resizable().frame(
                        width: 300, height: 124 * 3
                    ).foregroundStyle(Color.bluePure).rotationEffect(.degrees(30)).offset(
                        x: -180, y: -200)
                    Image("island-1").renderingMode(.template).resizable().frame(
                        width: 300, height: 124 * 3
                    ).foregroundStyle(Color.bluePure).rotationEffect(Angle(degrees: 90)).offset(
                        x: 300, y: -50)
                    Image("island-1").renderingMode(.template).resizable().frame(
                        width: 400, height: 124 * 3
                    ).foregroundStyle(Color.blueIce).offset(x: 150, y: 300)
                }.ignoresSafeArea()
            }
            
            VStack(alignment: .leading, spacing: 16) {
                Spacer()
                
                Text("Login")
                    .font(.raleway(50).bold())
                Text("Welcome Back!")
                    .font(.nunitoSans(19).weight(.light))
                    .padding(.top, 4)
                
                RoundedTextField(
                    fieldText: $vm.email,
                    hintText: "Email",
                    type: .email,
                    errorText: .constant("")
                )
                .focused($focusedField, equals: .email)
                .submitLabel(.go)
                .onSubmit(handleSubmit)
                .onChange(of: vm.email) { _, _ in vm.resetError() }
                
                if !vm.errorText.isEmpty {
                    Text(vm.errorText)
                        .foregroundColor(.red)
                        .font(.caption)
                        .transition(.opacity)
                        .accessibilityIdentifier("login_error_text")
                }
                
                LongButton(text: "Next", fill: true) { handleSubmit() }
                    .disabled(vm.isLoading)
                
                LongButton(text: "Cancel", fill: false) {
                    dismissKeyboard()
                    router.pop()
                }
                .disabled(vm.isLoading)
            }
            .padding(.horizontal)
            .contentShape(Rectangle())
            .onTapGesture { dismissKeyboard() }
            
            if vm.isLoading {
                ProgressInWorkView(val: $vm.isLoading)
            }
        }
        .onAppear { focusedField = .email }
    }
    
    private func handleSubmit() {
        dismissKeyboard()
        guard vm.validateEmail() else {
            focusedField = .email
            return
        }
        
        Task { @MainActor in
            vm.isLoading = true
            let exists = await authManager.checkIfEmailExists(email: vm.email)
            vm.isLoading = false
            
            if exists {
                if let userId = await getUserIdByEmail(vm.email),
                   let profile = await fetchProfile(userId: userId) {
                    
                    router.push(.password(profile: profile))
                } else {
                    vm.setNotFoundError()
                    focusedField = .email
                }
            } else {
                vm.setNotFoundError()
                focusedField = .email
            }
        }
    }
    
    private func dismissKeyboard() {
        focusedField = nil
    }
}

#Preview {
    LoginView()
}
