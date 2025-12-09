//
//  WelcomeView.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 7/12/2025.
//

import SwiftUI

// MARK: - Reusable Card View
struct WelcomeCardView: View {
    let text: String
    let i: Int
    @Binding var isLoading: Bool
    @EnvironmentObject var router: Router
    @EnvironmentObject var authManager: AuthManager
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 30)
                .fill(Color.clear)
            VStack {
                Text(text)
                    .font(.title)
                    .fontWeight(.semibold)
                    .foregroundColor(Color.primary)
                if i == 3 {
                    LongButton(text: "Get Started") {
                        isLoading = true
                        Task {
                            await authManager.updateProfile(userId: authManager.currentProfile.id, name: nil, image: nil, verified: nil, firstTime: false)
                            if let p = await authManager.fetchProfileByID(authManager.currentProfile.id) {
                                if !p.firstTime {
                                    router.replaceWith(.homepage)
                                } else {
                                    ToastManager.shared.showToast(message: "There was a problem, try again.", type: .error)
                                }
                            }
                        }
                        isLoading = false
                    }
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
        "Hello",
        "Welcome",
        "How are you doing",
        "Not doing much, huh?"
    ]
    
    var body: some View {
        GeometryReader { gm in
            ZStack(alignment: .center) {
                BackgroundIslands(count: 3)
                VStack(spacing: 20) {
                    // Paging Scroll View
                    TabView(selection: $currentPage) {
                        ForEach(texts.indices, id: \.self) { index in
                            VStack {
                                WelcomeCardView(text: texts[index], i: index, isLoading: $isLoading)
                                    .padding(.horizontal, 24)
                                    .tag(index)
                            }.padding(.horizontal)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    // Custom Page Indicator
                    HStack(spacing: 12) {
                        ForEach(texts.indices, id: \.self) { index in
                            Circle()
                                .frame(width: 20, height: 20)
                                .foregroundColor(
                                    currentPage == index ? Color.apb : .gray.opacity(0.4)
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
    WelcomeView().environmentObject(Router()).environmentObject(AuthManager())
}
