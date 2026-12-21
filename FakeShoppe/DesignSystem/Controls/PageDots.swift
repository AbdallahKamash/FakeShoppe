//
//  PageDots.swift
//  FakeShoppe
//

import SwiftUI

/// Which step of a short flow is showing. Read by VoiceOver as "Step 1 of 2".
struct PageDots: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: Spacing.xs + 2) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == current ? Color.brand : Color.hairline)
                    .frame(width: index == current ? 22 : 8, height: 8)
            }
        }
        .animation(Motion.standard, value: current)
        .accessibilityElement()
        .accessibilityLabel("Step \(current + 1) of \(count)")
    }
}
