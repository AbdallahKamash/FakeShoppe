//
//  NavigationRootView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI
import Supabase

struct NavigationRootView: View {
    @Namespace private var bgNamespace
    @EnvironmentObject var router: Router
    @EnvironmentObject var authManager: AuthManager
    @Environment(ShopStore.self) private var shop
    @State private var didFinishAuthCheck = false
    
    /// The screen for a route, used both for the stack's root and for pushed screens.
    @ViewBuilder
    private func screen(for route: Route) -> some View {
        switch route {
        case .start: StartView()
        case .login: LoginView()
        case .createAccount: CreateAccountView()
        case .password: PasswordView()
        case .homepage: HomepageView()
        case .profile: ProfileView()
        case .forgotPassword(let email): ForgotPasswordView(email: email)
        case .welcome: WelcomeView()
        case .resetPassword: ResetPasswordView()
        case .verifyEmail: VerifyEmailView()
        case .product(let id):
            if let item = fakeItemsByID[id] {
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
        case .login, .createAccount, .password, .forgotPassword, .verifyEmail, .product:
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

    private var app: some View {
        Group {
            if didFinishAuthCheck {
                NavigationStack(path: $router.path) {
                    screen(for: router.root)
                        .environment(\.bgNamespace, bgNamespace)
                        .navigationBarBackButtonHidden(true)
                        .navigationDestination(for: Route.self) { route in
                            screen(for: route)
                                .environment(\.bgNamespace, bgNamespace)
                                .navigationBarBackButtonHidden(hidesBackButton(route))
                        }
                }
            } else {
                LaunchView()
            }
        }
        .onChange(of: authManager.pendingPasswordRecovery, initial: true) { _, pending in
            guard pending else { return }
            router.whenReady {
                // Idempotent: the recovery event and the link handler can both set the flag.
                router.showOnTopOfRoot(.resetPassword)
                authManager.pendingPasswordRecovery = false
            }
        }
        .task {
            // Debug builds only: open a screen with demo data (screenshots, UI tests).
            if let debugScreen = DebugLaunch.screen,
               DebugLaunch.prepare(debugScreen, router: router, auth: authManager, shop: shop) {
                didFinishAuthCheck = true
                router.markReady()
                return
            }

            await authManager.refreshSession()

            if case .authenticated = authManager.authState {
                // Show the saved profile at once; the server check below refreshes it.
                authManager.restoreStoredProfile()
                switch await authManager.validateStoredSession() {
                case .valid, .unreachable:
                    // When unreachable (offline, weak network), trust the stored session
                    // and the cached profile rather than signing the user out.
                    router.replaceWith(.homepage)
                case .invalid:
                    // Signed out elsewhere or the account was deleted: end the stale session.
                    await authManager.signOut()
                    authManager.clearProfile()
                }
            }

            withMotion(.quick) {
                didFinishAuthCheck = true
            }
            router.markReady()
        }
    }
}

/// Shown while the launch auth check runs, instead of a blank screen.
private struct LaunchView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "bag.circle.fill")
                .font(.system(size: 120))
                .foregroundStyle(Color.brand)
                .accessibilityHidden(true)
            ProgressView()
                .accessibilityLabel("Loading")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.surface)
    }
}
