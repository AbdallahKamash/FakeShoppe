//
//  FakeShoppeApp.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI
import Supabase

@main
struct FakeShoppeApp: App {
    @StateObject private var router = Router()
    @StateObject private var authManager = AuthManager()
    
    var body: some Scene {
        WindowGroup {
            NavigationRootView()
                .environmentObject(authManager)
                .environmentObject(router)
                .addGlobalToastSupport()
                .onOpenURL { url in
                    Task {
                        if let _ = try? await supabase.auth.session(from: url) {
                            if url.scheme == "fakeshoppe", url.host == "recovery" {
                                
                                await authManager.handleRecoverySession()
                                router.reset()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                                    router.push(.resetPassword)
                                }
                                
                            }
                            if url.scheme == "fakeshoppe", url.host == "signup" {
                                
                                await authManager.handleRecoverySession()
                                await authManager.updateProfile(userId: authManager.currentProfile.id, name: nil, image: nil, verified: true, firstTime: true)
                                if authManager.currentProfile.firstTime {
                                    router.replaceWith(.welcome)
                                } else {
                                    router.replaceWith(.homepage)
                                }
                            }
                        } else {
                            
                        }
                        
                    }
                }
        }
    }
}
