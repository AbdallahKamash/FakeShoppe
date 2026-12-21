//
//  SectionHeader.swift
//  FakeShoppe
//

import SwiftUI

/// A section title with a control on the right (See All, a timer). When both don't fit on
/// one line, as at large text sizes, the control moves under the title instead of the
/// title breaking mid-word.
struct SectionHeader<Trailing: View>: View {
    let title: String
    @ViewBuilder let trailing: Trailing

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                SectionTitle(title: title).fixedSize()
                Spacer()
                trailing.fixedSize()
            }
            VStack(alignment: .leading, spacing: 0) {
                SectionTitle(title: title)
                trailing.padding(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

extension SectionHeader where Trailing == EmptyView {
    /// A plain section heading with nothing on the right.
    init(title: String) {
        self.init(title: title) { EmptyView() }
    }
}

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
