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
            await authManager.refreshSession()

            if case .authenticated = authManager.authState {
                // The session's email is the source of truth; the saved profile is a fallback.
                let email = authManager.currentUser()?.email ?? authManager.storedProfile?.email ?? ""
                switch await authManager.checkIfEmailExists(email) {
                case .exists, .failed:
                    // On .failed (offline, weak network) trust the stored session and the
                    // cached profile rather than signing the user out.
                    authManager.restoreStoredProfile()

                    if authManager.currentProfile.id.isEmpty, let userID = authManager.currentUser()?.id.uuidString {
                        _ = await authManager.fetchProfileByID(userID)
                    }

                    router.replaceWith(.homepage)
                case .notFound:
                    // The account was removed on the server: end the stale session.
                    await authManager.signOut()
                    authManager.clearProfile()
                }
            }

            withAnimation(.snappy) {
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
                .resizable()
                .frame(width: 128, height: 128)
                .foregroundStyle(Color.brandPrimary)
                .accessibilityHidden(true)
            ProgressView()
                .accessibilityLabel("Loading")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.invertedPrimary)
    }
}
