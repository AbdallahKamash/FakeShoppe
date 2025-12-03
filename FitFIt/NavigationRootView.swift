//
//  NavigationRootView.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import Combine
import SwiftUI

struct NavigationRootView: View {
    @Namespace private var bgNamespace
    @EnvironmentObject var router: Router

    var body: some View {
        NavigationStack(path: $router.path) {
            StartView()
                .environment(\.bgNamespace, bgNamespace)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .start: StartView().environment(\.bgNamespace, bgNamespace)
                    case .login: LoginView().environment(\.bgNamespace, bgNamespace)
                    case .createAccount: CreateAccountView().environment(\.bgNamespace, bgNamespace)
                    case .password: PasswordView().environment(\.bgNamespace, bgNamespace)
                    case .forgotPassword:
                        PasswordRecoveryView().environment(\.bgNamespace, bgNamespace)
                    }
                }
        }
    }
}
