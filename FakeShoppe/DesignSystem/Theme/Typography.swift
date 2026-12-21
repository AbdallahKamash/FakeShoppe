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
    private static let displayFace = "Bricolage Grotesque"

    /// The loudest text on a screen: a collection's name on its photo, the Shop title, the
    /// flash sale. 44 pt, extra bold; use with `.tracking(-1)`.
    static let display = Font.custom(displayFace, size: 44, relativeTo: .largeTitle).weight(.heavy)

    /// Top-level screen titles. 34 pt, extra bold, scales like `.largeTitle`.
    static let screenTitle = Font.custom(displayFace, size: 34, relativeTo: .largeTitle).weight(.heavy)

    /// Collection heroes and the order confirmation. 28 pt, extra bold, scales like `.title`.
    static let hero = Font.custom(displayFace, size: 28, relativeTo: .title).weight(.heavy)

    /// Section headers such as "New in". 22 pt, bold, scales like `.title2`.
    static let section = Font.custom(displayFace, size: 22, relativeTo: .title2).weight(.bold)

    /// Yellow sticker labels. 11 pt, extra bold; use with `.textCase(.uppercase)` and `.tracking(0.4)`.
    static let sticker = Font.custom(displayFace, size: 11, relativeTo: .caption2).weight(.heavy)

    /// Prices: system subheadline with tabular digits so columns line up.
    static let price = Font.subheadline.monospacedDigit()
}
