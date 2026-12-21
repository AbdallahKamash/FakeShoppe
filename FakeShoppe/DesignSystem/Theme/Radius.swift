//
//  Radius.swift
//  FakeShoppe
//

import SwiftUI

/// Corner radii (see DESIGN.md → Radius). Always used with `.continuous` corners.
nonisolated enum Radius {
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
