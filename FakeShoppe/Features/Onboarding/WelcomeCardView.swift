//
//  WelcomeCardView.swift
//  FakeShoppe
//

import SwiftUI

struct WelcomeCardView: View {
    @Environment(\.toast) private var toast
    let text: String
    let i: Int
    @Binding var isLoading: Bool
    @Environment(Router.self) var router
    @Environment(AuthManager.self) var authManager
    
    var body: some View {
        ZStack {
            RoundedRectangle(Radius.band)
                .fill(Color.clear)
            VStack {
                Text(text)
                    .font(.title)
                    .multilineTextAlignment(.center)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.textPrimary)
                if i == 3 {
                    Button("Get Started") {
                        guard !isLoading else { return }
                        isLoading = true
                        Task {
                            defer { isLoading = false }
                            do {
                                try await authManager.updateProfile(ProfileChanges(firstTime: false))
                                router.replaceWith(.homepage)
                            } catch {
                                toast("There was a problem, try again.", type: .error)
                            }
                        }
                    }
                    .buttonStyle(.primary)
                }
            }
        }
    }
}
