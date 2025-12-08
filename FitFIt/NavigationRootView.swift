//
//  NavigationRootView.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

struct NavigationRootView: View {
    @Namespace private var bgNamespace
    @EnvironmentObject var router: Router
    
    @ViewBuilder
    private func rootView(for route: Route) -> some View {
        switch route {
        case .start: StartView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .login: LoginView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .createAccount: CreateAccountView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .password: PasswordView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .homepage: HomePageView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .forgotPassword: ForgotPasswordView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .welcome: WelcomeView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .resetPassword: ResetPasswordView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        case .verifyEmail: VerifyEmailView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
        }
    }
    
    var body: some View {
        NavigationStack(path: $router.path) {
            rootView(for: router.root)
                .navigationBarBackButtonHidden(true)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .start: StartView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                    case .login: LoginView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                    case .createAccount: CreateAccountView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                    case .password: PasswordView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                    case .homepage: HomePageView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                    case .forgotPassword: ForgotPasswordView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                    case .welcome: WelcomeView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                    case .resetPassword: ResetPasswordView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                    case .verifyEmail: VerifyEmailView().environment(\.bgNamespace, bgNamespace).navigationBarBackButtonHidden()
                    }
                }
        }
    }
}
