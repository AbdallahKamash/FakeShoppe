//
//  FakeShoppeApp.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI
import Supabase

@main
struct FakeShoppeApp: App {
    @StateObject private var router = Router()
    @StateObject private var authManager = AuthManager()
    @State private var shop = ShopStore()
    
    var body: some Scene {
        WindowGroup {
            NavigationRootView()
                .environmentObject(authManager)
                .environmentObject(router)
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

        guard (try? await supabase.auth.session(from: url)) != nil else {
            // A confirmation link only signs in on the device that signed up, since it needs a
            // key saved there. Opened elsewhere it may still have confirmed the email.
            let message = link == .signupConfirmation
                ? "Couldn't finish signing in from this link. Enter the code from the email, or log in."
                : "This link is invalid or has expired. Please request a new one."
            ToastManager.shared.showToast(message: message, type: .error)
            return
        }

        switch link {
        case .passwordRecovery:
            await authManager.refreshSession()
            // The root view routes to Reset Password once it is ready. Supabase also
            // emits .passwordRecovery for implicit-flow links; PKCE links don't, so set it here.
            authManager.pendingPasswordRecovery = true
        case .signupConfirmation:
            await authManager.refreshSession()
            do {
                guard let user = authManager.currentUser() else { throw AuthError.sessionMissing }
                try await authManager.finishEmailConfirmation(for: user)
            } catch {
                ToastManager.shared.showToast(message: "Your email is confirmed, but we couldn't update your profile. Please try again.", type: .error)
            }
            let destination: Route = authManager.currentProfile.firstTime ? .welcome : .homepage
            // Wait for the launch check on a cold launch, so it can't replace this with Homepage.
            router.whenReady {
                router.replaceWith(destination)
            }
        }
    }
}
