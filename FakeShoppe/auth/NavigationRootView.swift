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
    
    @ViewBuilder
    private func rootView(for route: Route) -> some View {
        switch route {
        case .start: StartView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .login: LoginView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .createAccount: CreateAccountView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .password: PasswordView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .homepage: HomepageView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .profile: ProfileView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .forgotPassword: ForgotPasswordView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .welcome: WelcomeView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .resetPassword: ResetPasswordView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .verifyEmail: VerifyEmailView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        }
    }
    
    var body: some View {
        Group {
            if didFinishAuthCheck {
                NavigationStack(path: $router.path) {
                    rootView(for: router.root)
                        .navigationBarBackButtonHidden(true)
                        .navigationDestination(for: Route.self) { route in
                            switch route {
                            case .start: StartView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                            case .login: LoginView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                            case .createAccount: CreateAccountView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                            case .password: PasswordView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                            case .homepage: HomepageView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                            case .profile: ProfileView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                            case .forgotPassword: ForgotPasswordView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                            case .welcome: WelcomeView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                            case .resetPassword: ResetPasswordView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                            case .verifyEmail: VerifyEmailView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                            }
                        }
                }
            } else {
                LaunchView()
            }
        }
        .task {
            await authManager.handleRecoverySession()

            if case .authenticated = authManager.authState {
                switch await authManager.checkIfEmailExists(authManager.storedProfileEmail) {
                case .exists, .failed:
                    // On .failed (offline, weak network) trust the stored session and the
                    // cached profile rather than signing the user out.
                    let restoredProfile = Profile(
                        id: authManager.storedProfileId,
                        name: authManager.storedProfileName,
                        email: authManager.storedProfileEmail,
                        image: authManager.storedProfileImage.isEmpty ? nil : authManager.storedProfileImage,
                        firstTime: authManager.storedProfileFirstTime,
                        verified: authManager.storedProfileVerified
                    )

                    authManager.currentProfile = restoredProfile

                    if restoredProfile.id.isEmpty, let userID = authManager.currentUser()?.id.uuidString {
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
                .foregroundStyle(Color.apb)
                .accessibilityHidden(true)
            ProgressView()
                .accessibilityLabel("Loading")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.invertedPrimary)
    }
}
