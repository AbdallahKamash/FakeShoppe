//
//  ColorFamily.swift
//  FakeShoppe
//

import SwiftUI

/// The catalog names over 40 colours ("Heather Grey", "Washed Black"); filters group
/// them into a handful people actually choose between.
nonisolated enum ColorFamily: String, CaseIterable, Codable, Sendable, Identifiable {
    case black = "Black", white = "White", grey = "Grey", blue = "Blue", green = "Green"
    case brown = "Brown", red = "Red", yellow = "Yellow", metal = "Metal"

    var id: String { rawValue }

    /// The family of a catalog colour. Two-tone colours ("Black/White") go by their first tone.
    init(colorName: String) {
        let name = colorName.split(separator: "/").first.map(String.init)?.lowercased() ?? ""
        let words: [(ColorFamily, [String])] = [
            (.black, ["black", "charcoal"]),
            (.white, ["white", "cream", "ecru", "bone", "oatmeal", "natural"]),
            (.metal, ["silver", "gold", "steel"]),
            (.grey, ["grey", "slate"]),
            (.blue, ["navy", "blue", "indigo", "sky"]),
            (.green, ["green", "forest", "olive", "sage"]),
            (.red, ["red", "burgundy", "rust"]),
            (.yellow, ["mustard", "volt", "yellow"]),
        ]
        self = words.first { family in family.1.contains { name.contains($0) } }?.0 ?? .brown
    }

    var swatch: Color {
        switch self {
        case .black: Color(white: 0.1)
        case .white: Color(white: 0.96)
        case .grey: Color(white: 0.55)
        case .blue: Color(red: 0.16, green: 0.27, blue: 0.55)
        case .green: Color(red: 0.32, green: 0.42, blue: 0.27)
        case .brown: Color(red: 0.55, green: 0.38, blue: 0.24)
        case .red: Color(red: 0.62, green: 0.16, blue: 0.16)
        case .yellow: Color(red: 0.85, green: 0.72, blue: 0.2)
        case .metal: Color(red: 0.72, green: 0.7, blue: 0.62)
        }
    }
}
