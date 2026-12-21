//
//  WelcomeView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 7/12/2025.
//

import SwiftUI

struct WelcomeCardView: View {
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
                    .foregroundColor(Color.primary)
                if i == 3 {
                    Button("Get Started") {
                        guard !isLoading else { return }
                        isLoading = true
                        Task {
                            defer { isLoading = false }
                            do {
                                try await authManager.updateProfile(userId: authManager.currentProfile.id, name: nil, image: nil, verified: nil, firstTime: false)
                            } catch {
                                ToastManager.shared.showToast(message: "There was a problem, try again.", type: .error)
                                return
                            }
                            if let p = await authManager.fetchProfileByID(authManager.currentProfile.id), !p.firstTime {
                                router.replaceWith(.homepage)
                            } else {
                                ToastManager.shared.showToast(message: "There was a problem, try again.", type: .error)
                            }
                        }
                    }
                    .buttonStyle(.primary)
                }
            }
        }
    }
}

// MARK: - Welcome View
struct WelcomeView: View {
    @State private var currentPage: Int = 0
    
    @State private var isLoading: Bool = false
    
    private let texts = [
        "Welcome to FakeShoppe",
        "Discover new arrivals every week",
        "Save favourites to your wishlist",
        "You're all set"
    ]
    
    var body: some View {
        Group {
            ZStack(alignment: .center) {
                BackgroundIslands(count: 3)
                VStack(spacing: 20) {
                    // Paging Scroll View
                    TabView(selection: $currentPage) {
                        ForEach(texts.indices, id: \.self) { index in
                            VStack {
                                WelcomeCardView(text: texts[index], i: index, isLoading: $isLoading)
                                    .padding(.horizontal, 24)
                            }
                            .padding(.horizontal)
                            // The tag must be on the TabView page itself, or the selection never changes.
                            .tag(index)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    // Custom Page Indicator
                    HStack(spacing: 12) {
                        ForEach(texts.indices, id: \.self) { index in
                            Circle()
                                .frame(width: 20, height: 20)
                                .foregroundColor(
                                    currentPage == index ? Color.brand : Color.textSecondary
                                )
                        }
                    }
                }
                if isLoading {
                    ProgressInWorkView(val: isLoading)
                }
            }
        }
    }
}

#Preview {
    WelcomeView().previewEnvironment()
}
