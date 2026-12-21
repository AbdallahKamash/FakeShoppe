//
//  LaunchView.swift
//  FakeShoppe
//

import SwiftUI

/// Shown while the launch check reads the stored session. That is usually
/// instant, so the brand mark only fades in after 300 ms and there is no spinner.
struct LaunchView: View {
    @State private var showsMark = false

    var body: some View {
        Color.ground
            .ignoresSafeArea()
            .overlay {
                Image(systemName: "bag.fill")
                    .font(.system(size: 64, weight: .semibold))
                    .foregroundStyle(Color.onBrand)
                    .frame(width: 112, height: 112)
                    .background(Color.brandBand, in: RoundedRectangle(Radius.xl))
                    .opacity(showsMark ? 1 : 0)
                    .accessibilityLabel("FakeShoppe is loading")
            }
            .task {
                try? await Task.sleep(for: .milliseconds(300))
                withMotion(.standard) { showsMark = true }
            }
    }
}
