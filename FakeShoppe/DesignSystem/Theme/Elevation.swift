//
//  Elevation.swift
//  FakeShoppe
//

import SwiftUI

/// The one shadow in the app (see DESIGN.md → Elevation). Only for things that
/// float above content, such as the toast. Cards stay flat.
private struct FloatingShadow: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content.shadow(color: .black.opacity(colorScheme == .dark ? 0.4 : 0.12), radius: 24, y: 8)
    }
}

extension View {
    func floatingShadow() -> some View {
        modifier(FloatingShadow())
    }
}
