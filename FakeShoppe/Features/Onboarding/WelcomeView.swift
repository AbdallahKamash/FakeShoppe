//
//  WelcomeView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 7/12/2025.
//

import SwiftUI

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
                Color.ground.ignoresSafeArea()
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
                                .foregroundStyle(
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
