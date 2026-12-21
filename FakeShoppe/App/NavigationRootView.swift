//
//  NavigationRootView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

struct NavigationRootView: View {
    @Environment(Router.self) var router
    @Environment(SessionStore.self) private var session
    @Environment(ProfileStore.self) private var profileStore
    @Environment(AuthCoordinator.self) private var auth
    @Environment(ShopStore.self) private var shop
    @State private var didFinishAuthCheck = false
    /// The tab open when the app was last left, restored on a warm launch. App-wide
    /// rather than per window: iOS drops window state when the app is force-quit.
    @AppStorage("lastTab") private var lastTab = HomeTab.shop.rawValue
    
    /// The screen for a route, used both for the stack's root and for pushed screens.
    @ViewBuilder
    private func screen(for route: Route) -> some View {
        switch route {
        case .start: StartView()
        case .signIn: SignInView()
        case .createAccount: CreateAccountView()
        case .homepage: HomepageView()
        case .profile: ProfileView()
        case .forgotPassword(let email): ForgotPasswordView(email: email)
        case .welcome: WelcomeView()
        case .resetPassword: ResetPasswordView()
        case .verifyEmail: VerifyEmailView()
        case .product(let id):
            if let item = shop.catalog.item(id: id) {
                ProductDetailView(item: item)
            } else {
                ContentUnavailableView("Item not found", systemImage: "shippingbox", description: Text("This product is no longer available."))
            }
        }
    }

    /// Whether a pushed screen hides the system back button (and with it, edge-swipe back).
    /// Only screens where going back would skip a required step hide it:
    /// - homepage/welcome/start are destinations, not steps to back out of;
    /// - resetPassword's Cancel ends the recovery session, which plain back would skip.
    private func hidesBackButton(_ route: Route) -> Bool {
        switch route {
        case .start, .homepage, .welcome, .profile, .resetPassword:
            return true
        case .signIn, .createAccount, .forgotPassword, .verifyEmail, .product:
            return false
        }
    }

    var body: some View {
        #if DEBUG
        // `-DebugScreen gallery` opens the design-system gallery instead of the app.
        if DebugLaunch.screen == "gallery" {
            DesignSystemGalleryView()
        } else {
            app
        }
        #else
        app
        #endif
    }

    @ViewBuilder
    private var app: some View {
        @Bindable var router = router
        Group {
            if didFinishAuthCheck {
                NavigationStack(path: $router.path) {
                    screen(for: router.root)
                        .navigationBarBackButtonHidden(true)
                        .navigationDestination(for: Route.self) { route in
                            screen(for: route)
                                .navigationBarBackButtonHidden(hidesBackButton(route))
                        }
                }
            } else {
                LaunchView()
            }
        }
        .onChange(of: session.pendingPasswordRecovery, initial: true) { _, pending in
            guard pending else { return }
            router.whenReady {
                // Idempotent: the recovery event and the link handler can both set the flag.
                router.showOnTopOfRoot(.resetPassword)
                session.pendingPasswordRecovery = false
            }
        }
        .task {
            // Debug builds only: open a screen with demo data (screenshots, UI tests).
            if let debugScreen = DebugLaunch.screen,
               DebugLaunch.prepare(debugScreen, router: router, profiles: profileStore, shop: shop) {
                didFinishAuthCheck = true
                router.markReady()
                return
            }

            await session.refresh()

            guard case .authenticated = session.authState else {
                lastTab = HomeTab.shop.rawValue
                finishLaunch()
                return
            }
            // A stored session goes straight to the Shop with the saved profile and the
            // last tab; the server check runs behind it.
            profileStore.restoreStored(for: session.currentUser)
            router.replaceWith(.homepage)
            if let tab = HomeTab(rawValue: lastTab) { router.selectedTab = tab }
            finishLaunch()

            let checkedUser = session.currentUser
            switch await auth.validateStoredSession() {
            case .valid, .unreachable:
                // When unreachable (offline, weak network), trust the stored session
                // and the cached profile rather than signing the user out.
                break
            case .invalid:
                // Signed out elsewhere or the account was deleted: end the stale session,
                // unless an email link signed someone else in while the check ran.
                guard session.currentUser == checkedUser else { break }
                await auth.signOut()
                lastTab = HomeTab.shop.rawValue
                router.replaceWith(.start)
            }
        }
        .onChange(of: router.selectedTab) { _, tab in lastTab = tab.rawValue }
    }

    private func finishLaunch() {
        withMotion(.quick) {
            didFinishAuthCheck = true
        }
        router.markReady()
    }
}
