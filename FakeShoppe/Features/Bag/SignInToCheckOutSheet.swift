//
//  SignInToCheckOutSheet.swift
//  FakeShoppe
//

import SwiftUI

/// Shown to guests at checkout: the bag comes along when they sign in.
struct SignInToCheckOutSheet: View {
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                Image(systemName: "bag.badge.plus").font(.largeTitle).foregroundStyle(Color.brand).accessibilityHidden(true)
                Text("Sign in to check out").font(.section).accessibilityAddTraits(.isHeader)
                Text("Your bag and saved items come with you, and you can follow your order from your account.")
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
                VStack(spacing: Spacing.sm) {
                    Button("Sign In") { open(.signIn) }.buttonStyle(.primary)
                    Button("Create Account") { open(.createAccount) }.buttonStyle(.secondary)
                    Button("Not Now", role: .cancel) { dismiss() }.buttonStyle(.tertiary)
                }
            }
            .padding(Spacing.xl)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.ground)
        .presentationDetents([.medium, .large])
    }

    private func open(_ route: AuthRoute) {
        dismiss()
        router.signIn(with: route, returningTo: .cart)
    }
}
