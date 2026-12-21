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
    @EnvironmentObject var router: Router
    @EnvironmentObject var authManager: AuthManager
    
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
                                try await authManager.updateProfile(userId: authManager.currentProfile.id, name: nil, image: nil, verified: nil, firstTime: false)
                            } catch {
                                toast("There was a problem, try again.", type: .error)
                                return
                            }
                            if let p = await authManager.fetchProfileByID(authManager.currentProfile.id), !p.firstTime {
                                router.replaceWith(.homepage)
                            } else {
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
