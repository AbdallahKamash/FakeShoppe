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
                
            }
        }
        .task {
            await authManager.handleRecoverySession()

            switch authManager.authState {
            case .authenticated:
                if await authManager.checkIfEmailExists(authManager.storedProfileEmail) {
                    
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
                } else {
                    await authManager.signOut()
                    authManager.clearProfile()
                    break
                }
            default:
                break
            }

            withAnimation(.snappy) {
                didFinishAuthCheck = true
            }
        }
    }
}
