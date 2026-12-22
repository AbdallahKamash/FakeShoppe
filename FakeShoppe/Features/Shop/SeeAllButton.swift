//
//  SeeAllButton.swift
//  FakeShoppe
//

import SwiftUI

/// "See all" beside a section title. VoiceOver hears which section it opens.
struct SeeAllButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button("See all", action: action)
            .font(.subheadline.weight(.semibold))
            .buttonStyle(.link)
            .padding(.trailing, Spacing.lg)
            .accessibilityLabel("See all, \(title)")
    }
}
