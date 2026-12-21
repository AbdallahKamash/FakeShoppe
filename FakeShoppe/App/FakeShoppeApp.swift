//
//  FakeShoppeApp.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

@main
struct FakeShoppeApp: App {
    @State private var router = Router()
    @State private var authManager: AuthManager

    init() {
        let client = SupabaseClientProvider.makeClient()
        _authManager = State(initialValue: AuthManager(
            auth: SupabaseAuthService(client: client),
            profiles: SupabaseProfileService(client: client)
        ))
    }
    @State private var shop = ShopStore()
    
    var body: some Scene {
        WindowGroup {
            NavigationRootView()
                .environment(authManager)
                .environment(router)
                .environment(shop)
                .addGlobalToastSupport()
                .onOpenURL { url in
                    Task { await handleDeepLink(url) }
                }
        }
    }

    /// Handles the email links Supabase sends (see `DeepLink`).
    @MainActor
    private func handleDeepLink(_ url: URL) async {
        guard let link = DeepLink(url: url) else { return }

        let user: AuthUser
        do {
            user = try await authManager.openSession(from: url)
        } catch {
            // A confirmation link only signs in on the device that signed up, since it needs a
            // key saved there. Opened elsewhere it may still have confirmed the email.
            let message = link == .signupConfirmation
                ? "Couldn't finish signing in from this link. Enter the code from the email, or log in."
                : "This link is invalid or has expired. Please request a new one."
            ToastManager.shared.show(message, type: .error)
            return
        }

        switch link {
        case .passwordRecovery:
            // The root view routes to Reset Password once it is ready. Supabase also
            // emits .passwordRecovery for implicit-flow links; PKCE links don't, so set it here.
            authManager.pendingPasswordRecovery = true
        case .signupConfirmation:
            do {
                try await authManager.finishEmailConfirmation(for: user)
            } catch {
                ToastManager.shared.show("Your email is confirmed, but we couldn't update your profile. Please try again.", type: .error)
            }
            let destination: Route = authManager.currentProfile.firstTime ? .welcome : .homepage
            // Wait for the launch check on a cold launch, so it can't replace this with Homepage.
            router.whenReady {
                router.replaceWith(destination)
            }
        }
    }
}
