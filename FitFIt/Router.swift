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

    func push(_ route: Route) {
        path.append(route)
    }

    func pop() {
        path.removeLast()
    }

    func popToRoot() {
        path.removeLast(path.count)
    }
}

enum Route: Hashable {
    case start
    case login
    case createAccount
    case password
    case forgotPassword
}
