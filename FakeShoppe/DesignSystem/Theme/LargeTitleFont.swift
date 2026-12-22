//
//  LargeTitleFont.swift
//  FakeShoppe
//

import SwiftUI
import UIKit

/// Sets the display typeface for the system's large titles. SwiftUI has no way to do
/// this; only the font changes, so the bar keeps its system background and behaviour.
@MainActor
enum LargeTitleFont {
    static func install() {
        guard Font.hasBrandLetters else { return }
        let descriptor = UIFontDescriptor(fontAttributes: [
            .family: "Bricolage Grotesque",
            .traits: [UIFontDescriptor.TraitKey.weight: UIFont.Weight.heavy],
        ])
        let font = UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: UIFont(descriptor: descriptor, size: 36))
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: font, .kern: -0.5]
    }
}
