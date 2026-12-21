//
//  AdaptiveGrid.swift
//  FakeShoppe
//

import SwiftUI

/// How many grid columns fit a width. Kept apart from the view so it can be tested
/// with the widths that matter (iPad split view, landscape iPhone).
nonisolated enum AdaptiveColumns {
    /// Product cards and category tiles are at least this wide, so a narrow iPhone
    /// gets two columns and a full-width iPad gets several, instead of two giant ones.
    static let minimumItemWidth: CGFloat = 150
    /// At accessibility text sizes names wrap a lot, so cards need much more room;
    /// a phone falls back to one column, a wide iPad still shows two or three.
    static let accessibilityMinimumItemWidth: CGFloat = 320

    static func minimumItemWidth(isAccessibilitySize: Bool) -> CGFloat {
        isAccessibilitySize ? accessibilityMinimumItemWidth : minimumItemWidth
    }

    /// The most columns of at least `minimumItemWidth` that fit in `width` with
    /// `spacing` between them; never fewer than one, so nothing is ever dropped.
    static func count(width: CGFloat, minimumItemWidth: CGFloat, spacing: CGFloat) -> Int {
        guard width > 0, minimumItemWidth > 0 else { return 1 }
        let fit = ((width + spacing) / (minimumItemWidth + spacing)).rounded(.down)
        return max(1, Int(fit))
    }
}

/// A vertical grid whose column count follows the width it is given, not the device,
/// so it adapts to iPad split view, Slide Over and landscape iPhone alike.
struct AdaptiveGrid<Content: View>: View {
    var spacing: CGFloat = Spacing.md
    var rowSpacing: CGFloat = Spacing.lg
    @ViewBuilder var content: () -> Content

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// The grid's own width; zero until the first layout, which gives one column.
    @State private var width: CGFloat = 0

    private var columns: [GridItem] {
        let minimum = AdaptiveColumns.minimumItemWidth(isAccessibilitySize: dynamicTypeSize.isAccessibilitySize)
        let count = AdaptiveColumns.count(width: width, minimumItemWidth: minimum, spacing: spacing)
        return Array(repeating: GridItem(.flexible(), spacing: spacing, alignment: .top), count: count)
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: rowSpacing, content: content)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.width
            } action: { newWidth in
                width = newWidth
            }
    }
}
