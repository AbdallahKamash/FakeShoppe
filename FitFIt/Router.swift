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
    
    func push(_ route: Route) {
        path.append(route)
    }
    
    func pop() {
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

enum Route: Hashable {
    case start
    case login
    case createAccount
    case password
    case passwordRecoveryFlow
    case homepage
}
