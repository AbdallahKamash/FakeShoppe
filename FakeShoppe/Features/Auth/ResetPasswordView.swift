//
//  ResetPasswordView.swift
//  FakeShoppe
//

import SwiftUI

/// Choose a new password, opened from the reset email (step 5.11). Saving keeps
/// the user signed in and takes them to the Shop.
struct ResetPasswordView: View {
    @Environment(\.toast) private var toast
    @Environment(Router.self) private var router
    @Environment(SessionStore.self) private var session
    @Environment(AuthCoordinator.self) private var auth

    @State private var model = ResetPasswordModel()
    @FocusState private var focus: ResetPasswordModel.Field?

    var body: some View {
        AuthScaffold(title: String(localized: "Choose a new password"), subtitle: subtitle) {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                FormField(label: String(localized: "New password"), text: $model.newPassword, kind: .password(validatesStrength: true),
                          error: $model.passwordError, focus: $focus, field: .password)
                    .submitLabel(.next)
                    .onSubmit { focus = .repeatPassword }

                VStack(alignment: .leading, spacing: Spacing.xs) {
                    FormField(label: String(localized: "Confirm password"), text: $model.repeatPassword,
                              kind: .password(validatesStrength: false), contentType: .newPassword,
                              error: $model.repeatError, focus: $focus, field: .repeatPassword)
                        .submitLabel(.done)
                        .onSubmit(save)
                    if model.passwordsMatch {
                        Label("Passwords match", systemImage: "checkmark.circle.fill")
                            .font(.footnote)
                            .foregroundStyle(Color.success)
                            .transition(.opacity)
                    }
                }
                .animation(Motion.quick, value: model.passwordsMatch)

                if let formError = model.formError {
                    FormErrorText(message: formError)
                }

                Button("Save and continue", action: save)
                    .buttonStyle(.primary)
                    .authPrimaryAction()
                    .isLoading(model.isLoading)
                    .padding(.top, Spacing.sm)
            }
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", action: cancel)
                    .disabled(model.isLoading)
            }
        }
        .onAppear { focus = .password }
    }

    /// The recovery link signed this user in, so the session has their email.
    private var subtitle: String? {
        session.currentUser?.email.map { String(localized: "For \($0)") }
    }

    private func save() {
        Task {
            if let firstTime = await model.save(using: auth) {
                focus = nil
                toast(String(localized: "Password changed. You're signed in."), type: .success)
                router.replaceWith(firstTime ? .welcome : .homepage)
            } else {
                focus = model.fieldToFix
            }
        }
    }

    private func cancel() {
        focus = nil
        Task {
            await model.cancel(using: auth)
            router.replaceWith(.start)
        }
    }
}

#Preview {
    NavigationStack { ResetPasswordView() }.previewEnvironment()
}
