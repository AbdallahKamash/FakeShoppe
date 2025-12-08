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

    var body: some View {
        RoundedRectangle(cornerRadius: 20)
            .fill(Color.cyan)
            .overlay(
                Text(text)
                    .font(.title)
                    .fontWeight(.semibold)
                    .foregroundColor(.black)
            )
    }
}

// MARK: - Welcome View
struct WelcomeView: View {
    @State private var currentPage: Int = 0

    private let texts = [
        "Hello",
        "Welcome",
        "How are you doing",
        "Not doing much, huh?"
    ]

    var body: some View {
        ZStack {
            // Background Circle
            Circle()
                .fill(Color.blue.opacity(0.2))
                .scaleEffect(1.4)
                .offset(y: -200)

            VStack(spacing: 20) {
                // Paging Scroll View
                TabView(selection: $currentPage) {
                    ForEach(texts.indices, id: \.self) { index in
                        WelcomeCardView(text: texts[index])
                            .padding(.horizontal, 24)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: 300)

                // Custom Page Indicator
                HStack(spacing: 12) {
                    ForEach(texts.indices, id: \.self) { index in
                        Circle()
                            .frame(width: 20, height: 20)
                            .foregroundColor(
                                currentPage == index ? .blue : .gray.opacity(0.4)
                            )
                    }
                }
            }
        }
    }
}

#Preview {
    WelcomeView()
}
