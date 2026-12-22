//
//  SignInView.swift
//  FakeShoppe
//

import SwiftUI

/// Email and password on one screen, so the Passwords app can fill both (step 5.2).
/// If someone signed in on this device before, it greets them by name with their
/// photo and the email filled in; "Not you?" forgets them (step 5.3).
struct SignInView: View {
    @Environment(\.toast) private var toast
    @Environment(Router.self) private var router
    @Environment(ProfileStore.self) private var profiles
    @Environment(AuthCoordinator.self) private var auth

    @State private var model = SignInModel()
    @FocusState private var focus: SignInModel.Field?

    private var returning: ProfileStore.LastAccount? { profiles.lastAccount }

    var body: some View {
        AuthScaffold(title: title, subtitle: String(localized: "Sign in to see your bag.")) {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                if let returning {
                    ReturningAccountCard(account: returning, photo: profiles.lastAccountPhoto) {
                        withMotion(.standard) {
                            profiles.forgetLastAccount()
                            model.email = ""
                            model.password = ""
                        }
                        focus = .email
                    }
                }

                FormField(label: String(localized: "Email"), text: $model.email, kind: .email,
                          error: $model.emailError, focus: $focus, field: .email)
                    .submitLabel(.next)
                    .onSubmit { focus = .password }

                VStack(alignment: .trailing, spacing: Spacing.sm) {
                    FormField(label: String(localized: "Password"), text: $model.password, kind: .password(validatesStrength: false),
                              error: $model.passwordError, focus: $focus, field: .password)
                        .submitLabel(.go)
                        .onSubmit(signIn)
                    Button("Forgot password?") {
                        router.push(.forgotPassword(email: model.email))
                    }
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.link)
                }

                if let formError = model.formError {
                    FormErrorText(message: formError)
                }

                Button("Sign in", action: signIn)
                    .buttonStyle(.primary)
                    .authPrimaryAction()
                    .isLoading(model.isLoading)

                AdaptiveRow(columnAlignment: .center, spacing: Spacing.xs) {
                    Text("New here?").foregroundStyle(Color.textSecondary)
                    Button("Create an account") { router.push(.createAccount) }
                        .fontWeight(.semibold)
                        .buttonStyle(.link)
                }
                .font(.subheadline)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        .onAppear {
            if model.email.isEmpty, let returning {
                model.email = returning.email
            }
            focus = model.email.isEmpty ? .email : .password
        }
    }

    private var title: String {
        returning.map { String(localized: "Welcome back, \($0.firstName)") } ?? String(localized: "Welcome back")
    }

    private func signIn() {
        Task {
            switch await model.signIn(using: auth) {
            case .signedIn(let firstTime):
                focus = nil
                router.replaceWith(firstTime ? .welcome : .homepage)
            case .mustConfirmEmail:
                focus = nil
                toast(String(localized: "We've sent you a new code."), type: .info)
                router.showOnTopOfRoot(.verifyEmail)
            case nil:
                focus = model.fieldToFix
            }
        }
    }
}

#Preview {
    NavigationStack { SignInView() }.previewEnvironment()
}
