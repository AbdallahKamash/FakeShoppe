//
//  LaunchView.swift
//  FakeShoppe
//

import SwiftUI

/// Shown while the launch auth check runs, instead of a blank screen.
struct LaunchView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "bag.circle.fill")
                .font(.system(size: 120))
                .foregroundStyle(Color.brand)
                .accessibilityHidden(true)
            ProgressView()
                .accessibilityLabel("Loading")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.surface)
    }
}
