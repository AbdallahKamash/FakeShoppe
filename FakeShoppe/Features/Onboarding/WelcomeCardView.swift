//
//  WelcomeCardView.swift
//  FakeShoppe
//

import SwiftUI

struct WelcomeCardView: View {
    let text: String
    let i: Int
    /// Runs when the last card's "Get Started" is tapped.
    let onGetStarted: () -> Void
    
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
                    Button("Get Started", action: onGetStarted)
                    .buttonStyle(.primary)
                }
            }
        }
    }
}
