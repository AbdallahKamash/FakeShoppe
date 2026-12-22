//
//  AdaptiveRow.swift
//  FakeShoppe
//

import SwiftUI

/// A row that becomes a column at the accessibility text sizes, where two things side by
/// side would each get too little room for a whole word.
struct AdaptiveRow<Content: View>: View {
    var alignment = VerticalAlignment.center
    var columnAlignment = HorizontalAlignment.leading
    var spacing = Spacing.sm
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: columnAlignment, spacing: Spacing.xs))
            : AnyLayout(HStackLayout(alignment: alignment, spacing: spacing))
        layout { content }
    }
}
