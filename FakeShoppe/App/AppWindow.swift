//
//  AppWindow.swift
//  FakeShoppe
//

import SwiftUI

/// One window of the app. Navigation and toasts belong to the window, so two windows
/// (on iPad, or iPhone Duo's inner display) move independently; the account and the
/// bag are app-wide and shared.
struct AppWindow: View {
    let account: AccountStores
    @State private var router = Router()
    @State private var toasts = ToastManager()
    /// Set by `FakeShoppeApp` on this view; used to skip links to products that don't exist.
    @Environment(ShopStore.self) private var shop

    var body: some View {
        NavigationRootView()
            .environment(account)
            .environment(router)
            .addGlobalToastSupport(toasts)
            .onOpenURL { url in
                Task { await handleDeepLink(url) }
            }
            .onShopActivity { url in
                Task { await handleDeepLink(url) }
            }
            // Siri, Shortcuts and Control Center leave their link here.
            .onChange(of: LinkInbox.shared.url, initial: true) {
                if let url = LinkInbox.shared.take() { Task { await handleDeepLink(url) } }
            }
            .modifier(SystemIntegrations(account: account))
    }

    /// Handles a link that opened the app (see `DeepLink`): email links sign in through
    /// Supabase; shop links open a place once the launch check is done.
    private func handleDeepLink(_ url: URL) async {
        guard let link = DeepLink(url: url) else { return }
        guard link.isEmailLink else {
            // Wait for the launch check on a cold launch, so the restored place can't replace it.
            router.whenReady {
                router.open(link) { shop.catalog.contains($0) }
            }
            return
        }
        switch await account.coordinator.openEmailLink(link, url: url) {
        case .passwordRecovery:
            break // The root view routes to Reset Password once it is ready.
        case .emailConfirmed(let firstTime, let profileSaved):
            if !profileSaved {
                toasts.show(String(localized: "Your email is confirmed, but we couldn't update your profile. Please try again."), type: .error)
            }
            // Wait for the launch check on a cold launch, so it can't replace this with Homepage.
            router.whenReady {
                router.replaceWith(firstTime ? .welcome : .homepage)
            }
        case .linkFailed(let link):
            // A confirmation link only signs in on the device that signed up, since it needs a
            // key saved there. Opened elsewhere it may still have confirmed the email.
            let message = link == .signupConfirmation
                ? String(localized: "Couldn't finish signing in from this link. Enter the code from the email, or log in.")
                : String(localized: "This link is invalid or has expired. Please request a new one.")
            toasts.show(message, type: .error)
        }
    }
}
