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
    @State private var account: AccountStores
    @State private var toasts = ToastManager()

    @State private var shop: ShopStore

    init() {
        let environment = AppEnvironment.forLaunch()
        _account = State(initialValue: environment.makeAccountStores())
        _shop = State(initialValue: environment.makeShopStore())
    }
    
    var body: some Scene {
        WindowGroup {
            NavigationRootView()
                .environment(account)
                .environment(router)
                .environment(shop)
                .addGlobalToastSupport(toasts)
                .onOpenURL { url in
                    Task { await handleDeepLink(url) }
                }
        }
    }

    /// Handles the email links Supabase sends (see `DeepLink`).
    private func handleDeepLink(_ url: URL) async {
        guard let link = DeepLink(url: url) else { return }
        switch await account.coordinator.openEmailLink(link, url: url) {
        case .passwordRecovery:
            break // The root view routes to Reset Password once it is ready.
        case .emailConfirmed(let firstTime, let profileSaved):
            if !profileSaved {
                toasts.show("Your email is confirmed, but we couldn't update your profile. Please try again.", type: .error)
            }
            // Wait for the launch check on a cold launch, so it can't replace this with Homepage.
            router.whenReady {
                router.replaceWith(firstTime ? .welcome : .homepage)
            }
        case .linkFailed(let link):
            // A confirmation link only signs in on the device that signed up, since it needs a
            // key saved there. Opened elsewhere it may still have confirmed the email.
            let message = link == .signupConfirmation
                ? "Couldn't finish signing in from this link. Enter the code from the email, or log in."
                : "This link is invalid or has expired. Please request a new one."
            toasts.show(message, type: .error)
        }
    }
}
