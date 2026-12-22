//
//  ListNote.swift
//  FakeShoppe
//

import SwiftUI

/// The title above a list section, or the note under it. The system's own grey is too pale
/// on `ground` (3.4:1); this is `textSecondary`.
struct ListNote: View {
    private let text: Text

    init(_ key: LocalizedStringKey) { text = Text(key) }

    var body: some View { text.foregroundStyle(Color.textSecondary) }
}

extension Section where Parent == ListNote, Content: View, Footer == EmptyView {
    /// A list section with a readable title.
    init(heading: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.init(content: content, header: { ListNote(heading) })
    }
}
