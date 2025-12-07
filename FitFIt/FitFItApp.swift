//
//  FitFItApp.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

@main
struct FitFitApp: App {
    @StateObject private var router = Router()
    @StateObject private var authManager = AuthManager()

    var body: some Scene {
        WindowGroup {
            NavigationRootView()
                .environmentObject(router)
                .environmentObject(authManager)
        }
    }
}
