//
//  SectionTitle.swift
//  FakeShoppe
//

import SwiftUI

/// The heading text of a section inside a screen. The screen's own title is the
/// navigation title, so this is only for headings within the page.
struct SectionTitle: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.section)
            .padding(.leading)
            .padding(.vertical)
            // Lets VoiceOver users jump between sections with the headings rotor.
            .accessibilityAddTraits(.isHeader)
    }
}
