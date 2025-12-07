//
//  Router.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import Combine
import SwiftUI

final class Router: ObservableObject {
    
    @Published var path = NavigationPath()
    @Published var root: Route = .start
    @Published var lastScreenPopped: Bool = false
    
    func push(_ route: Route) {
        path.append(route)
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
    
    func replaceLast(with route: Route) {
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
    case password(profile: Profile?)
    case passwordRecoveryFlow
    case homepage
    case welcome
}
