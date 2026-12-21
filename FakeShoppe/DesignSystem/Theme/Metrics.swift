//
//  Metrics.swift
//  FakeShoppe
//

import SwiftUI

/// Spacing on a 4 pt base (see DESIGN.md → Spacing).
/// Leave more space above a section header (`xl`) than below it (`sm`).
enum Spacing {
    static let xxs: CGFloat = 2
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

/// Corner radii (see DESIGN.md → Radius). Always used with `.continuous` corners.
enum Radius {
    /// Stickers, small badges, image wells inside small tiles.
    static let sm: CGFloat = 8
    /// Inputs, image wells inside rows.
    static let md: CGFloat = 12
    /// Product cards.
    static let lg: CGFloat = 16
    /// Hero cards and large content blocks.
    static let xl: CGFloat = 22
    /// The bottom corners of the brand band.
    static let band: CGFloat = 30
}

extension RoundedRectangle {
    /// A continuous-corner rounded rectangle with a design-system radius.
    init(_ radius: CGFloat) {
        self.init(cornerRadius: radius, style: .continuous)
    }
}
