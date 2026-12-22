//
//  Color+Tokens.swift
//  FakeShoppe
//

import SwiftUI

/// The colour tokens of the design system (see DESIGN.md → Colour).
///
/// Each token is a colour set in `Assets.xcassets/Colors/` with Any, Dark and
/// Increase Contrast appearances. Xcode generates the `Color.brand`,
/// `Color.surface`, … accessors from the asset catalog, so views use those
/// directly; this list exists so tests can check every token is present.
nonisolated enum ColorToken: String, CaseIterable, Sendable {
    case brand, brandBand, brandSoft
    case onBrand, onBrandSecondary, onBrandTint
    case sticker, ink
    case ground, surface, surfaceSunken
    case textPrimary, textSecondary, hairline, fieldOutline
    case success, warning, danger
}
