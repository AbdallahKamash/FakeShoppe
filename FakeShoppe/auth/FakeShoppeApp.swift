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
            ToastManager.shared.showToast(message: "This link is invalid or has expired. Please request a new one.", type: .error)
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
                // The first session after sign-up: this creates the profile row (and uploads the
                // photo chosen on Create Account), then marks the email as verified.
                guard let user = authManager.currentUser() else { throw AuthError.sessionMissing }
                try await authManager.loadProfile(for: user)
                try await authManager.updateProfile(userId: user.id.uuidString, name: nil, image: nil, verified: true, firstTime: nil)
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
