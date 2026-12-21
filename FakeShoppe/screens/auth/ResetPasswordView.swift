//
//  ResetPasswordView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 7/12/2025.
//

import SwiftUI
import Supabase

struct ResetPasswordView: View {
    enum Field {
        case newPassword
        case repeatPassword
    }
    
    @FocusState private var focusedField: Field?
    
    @EnvironmentObject var router: Router
    @EnvironmentObject var authManager: AuthManager
    
    @State private var newPassword = ""
    @State private var newPasswordRepeat = ""
    @State private var errorText = ""
    @State private var passwordError = ""
    @State private var isLoading = false
    
    private func validatePasswords() -> String? {
        if !passwordError.isEmpty { return passwordError }
        if newPassword.isEmpty { return "Password can't be empty" }
        if newPassword != newPasswordRepeat { return "Passwords do not match" }
        return nil
    }
    
    private func submitNext(from field: Field) {
        switch field {
        case .newPassword:
            focusedField = .repeatPassword
        case .repeatPassword:
            focusedField = nil
            UIApplication.shared.closeKeyboard()
        }
    }
    
    var body: some View {
        Group {
            ZStack(alignment: .top) {
                BackgroundIslands(count: 3)
                // A scroll view keeps both fields reachable above the keyboard;
                // the bottom anchor keeps the form at the bottom when it fits.
                ScrollView {
                    VStack(spacing: 20) {
                        Circle()
                            .frame(width: 105, height: 105)
                            .foregroundStyle(Color.surface)
                            .shadow(radius: 2)
                            .overlay {
                                Image("artist21")
                                    .resizable()
                                    .frame(width: 91, height: 91)
                                    .clipShape(Circle())
                            }
                    
                        // The recovery link signed this user in, so the session has their email.
                        Text(authManager.currentUser()?.email ?? "")
                            .font(.raleway(21).weight(.bold))
                            .padding(.top, 10)
                    
                        Text("Please set up a new password\nfor your account")
                            .font(.nunitoSans(19).weight(.light))
                            .multilineTextAlignment(.center)
                            .padding(.vertical, 20)
                    
                        RoundedTextField(
                            fieldText: $newPassword,
                            hintText: "New Password",
                            type: .password,
                            errorText: $passwordError,
                            focusedField: $focusedField,
                            field: .newPassword
                        )
                        .onChange(of: newPassword) { _, _ in
                            // passwordError belongs to the field's strength check; only clear the general error.
                            errorText = ""
                        }
                        .submitLabel(.next)
                        .onSubmit {
                            submitNext(from: .newPassword)
                        }
                    
                        RoundedTextField(
                            fieldText: $newPasswordRepeat,
                            hintText: "Repeat Password",
                            type: .password,
                            errorText: .constant(""),
                            focusedField: $focusedField,
                            field: .repeatPassword
                        )
                        .onChange(of: newPasswordRepeat) { _, _ in
                            errorText = ""
                        }
                        .submitLabel(.done)
                        .onSubmit {
                            submitNext(from: .repeatPassword)
                        }
                    
                        if !errorText.isEmpty {
                            Text(errorText)
                                .font(.nunitoSans(13))
                                .foregroundStyle(Color.danger)
                                .padding(.top, 4)
                        }
                    
                        Group {
                            Button("Save") {
                                Task {
                                    isLoading = true
                                    errorText = ""
                                
                                    if let validationError = validatePasswords() {
                                        errorText = validationError
                                        isLoading = false
                                        ToastManager.shared.showToast(message: errorText, type: .error)
                                        return
                                    }
                                
                                    do {
                                        try await authManager.resetPasswordFromRecoveryLink(newPassword: newPassword)
                                        ToastManager.shared.showToast(message: "Password reset successfully", type: .success)
                                        await authManager.signOut()
                                        authManager.clearProfile()
                                        router.replaceWith(.start)
                                        isLoading = false
                                    } catch {
                                        errorText = error.localizedDescription
                                        ToastManager.shared.showToast(message: errorText, type: .error)
                                        isLoading = false
                                    }
                                }
                            }
                            .buttonStyle(.primary).padding(.horizontal, 50)
                            Button("Cancel") {
                                // The recovery link signed the user in; end that session so
                                // the next launch doesn't skip straight to the homepage.
                                Task {
                                    await authManager.signOut()
                                    authManager.clearProfile()
                                    router.replaceWith(.start)
                                }
                            }
                            .buttonStyle(.tertiary)
                        }
                    }.padding(.horizontal)
                }
                .scrollIndicators(.hidden)
                .defaultScrollAnchor(.bottom)
                .scrollDismissesKeyboard(.interactively)
                if isLoading {
                    ProgressInWorkView(val: isLoading)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                focusedField = nil
                UIApplication.shared.closeKeyboard()
            }
        }.onAppear {
            focusedField = .newPassword
        }
        .navigationBarBackButtonHidden()
    }
}
