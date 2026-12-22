//
//  WordsFirst.swift
//  FakeShoppe
//

import SwiftUI

/// Drops a label's decorative icon at the accessibility text sizes, where it would push the
/// words into breaking.
struct WordsFirst: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        if dynamicTypeSize.isAccessibilitySize { content.labelStyle(.titleOnly) } else { content }
    }
}
