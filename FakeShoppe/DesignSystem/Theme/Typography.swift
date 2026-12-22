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

    /// Bricolage Grotesque has no Arabic letters; in Arabic the system typeface takes its place.
    static let hasBrandLetters = Bundle.main.preferredLocalizations.first?.hasPrefix("ar") != true

    /// The display typeface, scaling like `style`.
    static func brand(_ size: CGFloat, _ style: TextStyle) -> Font {
        hasBrandLetters ? .custom(displayFace, size: size, relativeTo: style) : .system(style)
    }

    /// The loudest text on a screen: a collection's name on its photo, the Shop title, the
    /// flash sale. 44 pt, extra bold; use with `.tracking(-1)`.
    static let display = brand(44, .largeTitle).weight(.heavy)

    /// Top-level screen titles. 34 pt, extra bold, scales like `.largeTitle`.
    static let screenTitle = brand(34, .largeTitle).weight(.heavy)

    /// Collection heroes and the order confirmation. 28 pt, extra bold, scales like `.title`.
    static let hero = brand(28, .title).weight(.heavy)

    /// Section headers such as "New in". 22 pt, bold, scales like `.title2`.
    static let section = brand(22, .title2).weight(.bold)

    /// Yellow sticker labels. 11 pt, extra bold; use with `.textCase(.uppercase)` and `.tracking(0.4)`.
    static let sticker = brand(11, .caption2).weight(.heavy)

    /// Prices: system subheadline with tabular digits so columns line up.
    static let price = Font.subheadline.monospacedDigit()
}
