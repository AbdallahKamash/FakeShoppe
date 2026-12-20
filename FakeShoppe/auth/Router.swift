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

    /// False until the launch auth check has picked the root screen.
    private(set) var isReady = false
    private var actionsWhenReady: [() -> Void] = []

    /// Runs `action` now, or once the launch check is done. Used for navigation
    /// triggered by an email link, so a cold launch can't override it.
    func whenReady(_ action: @escaping () -> Void) {
        if isReady {
            action()
        } else {
            actionsWhenReady.append(action)
        }
    }

    /// Called by the root view when the launch check has finished.
    func markReady() {
        guard !isReady else { return }
        isReady = true
        let actions = actionsWhenReady
        actionsWhenReady = []
        actions.forEach { $0() }
    }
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
    
    /// Shows `route` directly on top of the current root. Safe to call more than once:
    /// repeating it doesn't stack another copy of the screen.
    func showOnTopOfRoot(_ route: Route) {
        path = NavigationPath([route])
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
