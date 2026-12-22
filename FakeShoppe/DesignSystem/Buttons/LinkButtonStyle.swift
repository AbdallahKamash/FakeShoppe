//
//  LinkButtonStyle.swift
//  FakeShoppe
//

import SwiftUI

/// A text button inside content: "See all", "Forgot password?", "Undo". The 44 pt area is
/// part of the button here; a frame put around a button makes room but doesn't take taps.
struct LinkButtonStyle: ButtonStyle {
    var color = Color.brand
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isEnabled ? color : Color.textSecondary)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
            .animation(Motion.quick, value: configuration.isPressed)
    }
}

/// A round symbol over a photo: the heart and the plus on a card. Drawn at 32 pt, tapped at 44.
struct PhotoButtonStyle: ButtonStyle {
    var color = Color.textPrimary
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(.iconOnly)
            .foregroundStyle(color)
            // The circle has a fixed size, so its symbol stops growing with it.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .frame(width: 32, height: 32)
            .background(Color.surface.opacity(0.9), in: Circle())
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.9 : 1)
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
            .animation(Motion.quick, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == LinkButtonStyle {
    static var link: LinkButtonStyle { LinkButtonStyle() }
    static func link(_ color: Color) -> LinkButtonStyle { LinkButtonStyle(color: color) }
}
