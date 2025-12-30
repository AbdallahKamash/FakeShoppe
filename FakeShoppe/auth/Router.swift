//
//  Router.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import Combine
import SwiftUI

final class Router: ObservableObject {
    
    @Published var path = NavigationPath()
    @Published var root: Route = .start
    @Published var lastScreenPopped: Bool = false
    
    func preload(_ route: Route) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            path.append(route)
        }
    }
    
    func push(_ route: Route) {
        path.append(route)
    }
    
    func backHomeThen(_ route: Route) {
        self.reset()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.push(route)
        }
    }
    
    func pop() {
        lastScreenPopped = true
        path.removeLast()
    }
    
    func popToRoot() {
        path.removeLast(path.count)
    }
    
    func reset() {
        path = NavigationPath()
    }
    
    func replaceWith(_ route: Route) {
        root = route
        path = NavigationPath()
    }
    
    func replaceLastWith(_ route: Route) {
        if !path.isEmpty {
            path.removeLast()
            path.append(route)
        }
    }
}

enum Route: Hashable, Equatable {
    case start
    case login
    case createAccount
    case verifyEmail
    case password
    case forgotPassword
    case resetPassword
    case profile
    case homepage
    case welcome
}
