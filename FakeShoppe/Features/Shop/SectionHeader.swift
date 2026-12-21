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
