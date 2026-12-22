//
//  CreateAccountView.swift
//  FakeShoppe
//

import SwiftUI

/// Sign-up on one screen: name, email and password (step 5.5). The photo is added
/// later, in Settings.
struct CreateAccountView: View {
    @Environment(Router.self) private var router
    @Environment(AuthCoordinator.self) private var auth

    @State private var model = CreateAccountViewModel()
    @FocusState private var focus: CreateAccountViewModel.Field?

    var body: some View {
        AuthScaffold(title: String(localized: "Create your account"),
                     subtitle: String(localized: "Takes a minute. Your bag follows you to any device.")) {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                FormField(label: String(localized: "Name"), text: $model.name, kind: .name, characterLimit: 50,
                          error: $model.nameError, focus: $focus, field: .name)
                    .submitLabel(.next)
                    .onSubmit { focus = .email }

                FormField(label: String(localized: "Email"), text: $model.email, kind: .email,
                          error: $model.emailError, focus: $focus, field: .email)
                    .submitLabel(.next)
                    .onSubmit { focus = .password }

                FormField(label: String(localized: "Password"), text: $model.password, kind: .password(validatesStrength: true),
                          error: $model.passwordError, focus: $focus, field: .password)
                    .submitLabel(.join)
                    .onSubmit(submit)

                if let formError = model.formError {
                    FormErrorText(message: formError)
                }

                Button("Create account", action: submit)
                    .buttonStyle(.primary)
                    .authPrimaryAction()
                    .isLoading(model.isLoading)
                    .padding(.top, Spacing.sm)

                AdaptiveRow(columnAlignment: .center, spacing: Spacing.xs) {
                    Text("Already have one?").foregroundStyle(Color.textSecondary)
                    Button("Sign in") { router.push(.signIn) }
                        .fontWeight(.semibold)
                        .buttonStyle(.link)
                }
                .font(.subheadline)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        // No field is focused at first: with the keyboard up, three fields and the button leave
        // no room for the title, and the screen would open without saying what it is.
    }

    private func submit() {
        Task {
            switch await model.submit(using: auth) {
            case .signedIn:
                focus = nil
                // "Confirm email" is off in this Supabase project, so there is nothing to verify.
                router.replaceWith(.welcome)
            case .mustConfirmEmail:
                focus = nil
                router.showOnTopOfRoot(.verifyEmail)
            case nil:
                focus = model.fieldToFix
            }
        }
    }
}

#Preview {
    NavigationStack { CreateAccountView() }.previewEnvironment()
}
