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

    /// Handles the email links Supabase sends (`FakeShoppe://recovery`, `FakeShoppe://signup`).
    /// URL schemes are case-insensitive, and `URL.scheme` keeps the case it was written in,
    /// so the comparison is done on the lowercased value.
    @MainActor
    private func handleDeepLink(_ url: URL) async {
        guard url.scheme?.lowercased() == "fakeshoppe" else { return }

        guard (try? await supabase.auth.session(from: url)) != nil else {
            ToastManager.shared.showToast(message: "This link is invalid or has expired. Please request a new one.", type: .error)
            return
        }

        switch url.host?.lowercased() {
        case "recovery":
            await authManager.handleRecoverySession()
            router.reset()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                router.push(.resetPassword)
            }
        case "signup":
            await authManager.handleRecoverySession()
            // On a cold launch from the email link no profile is loaded yet, so take the id from the session.
            let userId = authManager.currentUser()?.id.uuidString ?? authManager.currentProfile.id
            await authManager.updateProfile(userId: userId, name: nil, image: nil, verified: true, firstTime: true)
            if authManager.currentProfile.firstTime {
                router.replaceWith(.welcome)
            } else {
                router.replaceWith(.homepage)
            }
        default:
            break
        }
    }
}
