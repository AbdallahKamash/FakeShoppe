//
//  Router.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import Combine
import SwiftUI

@MainActor
final class Router: ObservableObject {
    
    @Published var path = NavigationPath()
    @Published var root: Route = .start
    @Published var lastScreenPopped: Bool = false
    
    func push(_ route: Route) {
        path.append(route)
    }
    
    func reset() {
        path = NavigationPath()
    }
    
    func backHomeThen(_ route: Route) {
        self.reset()
        Task {
            try? await Task.sleep(for: .milliseconds(200))
            self.push(route)
        }
    }
    
    func pop() {
        // A root screen has nothing to pop; removeLast() on an empty path crashes.
        guard !path.isEmpty else { return }
        lastScreenPopped = true
        path.removeLast()
    }
    
    func replaceWith(_ route: Route) {
        root = route
        path = NavigationPath()
    }
}

enum Route: Hashable, Equatable {
    case start
    case login
    case createAccount
    case verifyEmail
    case password
    /// Carries the account's email, so the screen doesn't depend on whatever profile is loaded.
    case forgotPassword(email: String)
    case resetPassword
    case profile
    case homepage
    case welcome
}
