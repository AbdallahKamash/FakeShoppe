//
//  Typography.swift
//  FakeShoppe
//

import SwiftUI

/// The type scale (see DESIGN.md → Typography and docs/redesign/typography.md).
///
/// Bricolage Grotesque is for display moments only. Everything else uses the
/// system text styles (SF Pro). Every style scales with Dynamic Type.
extension Font {
    private static let display = "Bricolage Grotesque"

    /// Top-level screen titles. 34 pt, extra bold, scales like `.largeTitle`.
    static let screenTitle = Font.custom(display, size: 34, relativeTo: .largeTitle).weight(.heavy)

    /// Collection heroes and the order confirmation. 28 pt, extra bold, scales like `.title`.
    static let hero = Font.custom(display, size: 28, relativeTo: .title).weight(.heavy)

    /// Section headers such as "New in". 22 pt, bold, scales like `.title2`.
    static let section = Font.custom(display, size: 22, relativeTo: .title2).weight(.bold)

    /// Yellow sticker labels. 11 pt, extra bold; use with `.textCase(.uppercase)` and `.tracking(0.4)`.
    static let sticker = Font.custom(display, size: 11, relativeTo: .caption2).weight(.heavy)

    /// Prices: system subheadline with tabular digits so columns line up.
    static let price = Font.subheadline.monospacedDigit()
}
