//
//  ResetPasswordView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 7/12/2025.
//

import SwiftUI

struct ResetPasswordView: View {
    @Environment(\.toast) private var toast
    enum Field {
        case newPassword
        case repeatPassword
    }
    
    @FocusState private var focusedField: Field?
    
    @Environment(Router.self) var router
    @Environment(SessionStore.self) private var session
    @Environment(AuthCoordinator.self) private var auth
    
    @State private var model = ResetPasswordModel()

    private func save() {
        focusedField = nil
        Task {
            if await model.save(session: session, auth: auth) {
                toast("Password reset successfully", type: .success)
                router.replaceWith(.start)
            } else {
                toast.failure(model.state)
            }
        }
    }

    private func cancel() {
        Task {
            await model.cancel(using: auth)
            router.replaceWith(.start)
        }
    }
    
    private func submitNext(from field: Field) {
        switch field {
        case .newPassword:
            focusedField = .repeatPassword
        case .repeatPassword:
            focusedField = nil
        }
    }
    
    var body: some View {
        Group {
            ZStack(alignment: .top) {
                Color.ground.ignoresSafeArea()
                // A scroll view keeps both fields reachable above the keyboard;
                // the bottom anchor keeps the form at the bottom when it fits.
                ScrollView {
                    VStack(spacing: 20) {
                        Circle()
                            .frame(width: 105, height: 105)
                            .foregroundStyle(Color.surface)
                            .overlay {
                                Image("artist21")
                                    .resizable()
                                    .frame(width: 91, height: 91)
                                    .clipShape(Circle())
                            }
                    
                        // The recovery link signed this user in, so the session has their email.
                        Text(session.currentUser?.email ?? "")
                            .font(.section)
                            .padding(.top, 10)
                    
                        Text("Please set up a new password\nfor your account")
                            .font(.body)
                            .multilineTextAlignment(.center)
                            .padding(.vertical, 20)
                    
                        FormField(
                            label: "New Password",
                            text: $model.newPassword,
                            kind: .password(validatesStrength: true),
                            error: $model.passwordError,
                            focus: $focusedField,
                            field: .newPassword
                        )
                        .submitLabel(.next)
                        .onSubmit {
                            submitNext(from: .newPassword)
                        }
                    
                        FormField(
                            label: "Repeat Password",
                            text: $model.repeatPassword,
                            kind: .password(validatesStrength: true),
                            error: .constant(""),
                            focus: $focusedField,
                            field: .repeatPassword
                        )
                        .submitLabel(.done)
                        .onSubmit {
                            submitNext(from: .repeatPassword)
                        }
                    
                        if let errorText = model.state.errorMessage {
                            Text(errorText)
                                .font(.footnote)
                                .foregroundStyle(Color.danger)
                                .padding(.top, 4)
                        }
                    
                        Group {
                            Button("Save", action: save)
                            .buttonStyle(.primary).padding(.horizontal, 50)
                            Button("Cancel", action: cancel)
                            .buttonStyle(.tertiary)
                        }
                    }.padding(.horizontal)
                }
                .scrollIndicators(.hidden)
                .defaultScrollAnchor(.bottom)
                .scrollDismissesKeyboard(.interactively)
                if model.state.isLoading {
                    ProgressInWorkView(val: true)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                focusedField = nil
            }
        }.onAppear {
            focusedField = .newPassword
        }
        .navigationBarBackButtonHidden()
    }
}
