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
    
    var body: some Scene {
        WindowGroup {
            NavigationRootView()
                .environmentObject(authManager)
                .environmentObject(router)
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
            await authManager.handleRecoverySession()
            router.reset()
            try? await Task.sleep(for: .seconds(1))
            router.push(.resetPassword)
        case .signupConfirmation:
            await authManager.handleRecoverySession()
            // On a cold launch from the email link no profile is loaded yet, so take the id from the session.
            let userId = authManager.currentUser()?.id.uuidString ?? authManager.currentProfile.id
            do {
                try await authManager.updateProfile(userId: userId, name: nil, image: nil, verified: true, firstTime: true)
            } catch {
                ToastManager.shared.showToast(message: "Your email is confirmed, but we couldn't update your profile. Please try again.", type: .error)
            }
            if authManager.currentProfile.firstTime {
                router.replaceWith(.welcome)
            } else {
                router.replaceWith(.homepage)
            }
        }
    }
}
