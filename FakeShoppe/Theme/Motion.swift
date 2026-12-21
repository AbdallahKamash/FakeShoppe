//
//  Motion.swift
//  FakeShoppe
//

import SwiftUI

/// The three motion tokens (see DESIGN.md → Motion).
///
/// - `quick`: press feedback, toggles, the heart, small state changes.
/// - `standard`: content changes and swaps.
/// - `emphasized`: the signature moments only (the Bag filling, the order sticker sealing).
///
/// With Reduce Motion on, every token becomes a short crossfade-friendly ease.
enum Motion {
    case quick, standard, emphasized

    var animation: Animation {
        switch self {
        case .quick: .snappy(duration: 0.2)
        case .standard: .smooth(duration: 0.35)
        case .emphasized: .bouncy(duration: 0.5, extraBounce: 0.1)
        }
    }

    /// The token's animation, or a 0.2 s ease when Reduce Motion is on.
    func animation(reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : animation
    }
}

/// `withAnimation` using a motion token, honouring Reduce Motion.
@MainActor
@discardableResult
func withMotion<Result>(
    _ motion: Motion,
    reduceMotion: Bool? = nil,
    _ body: () throws -> Result
) rethrows -> Result {
    let reduceMotion = reduceMotion ?? UIAccessibility.isReduceMotionEnabled
    return try withAnimation(motion.animation(reduceMotion: reduceMotion), body)
}

private struct MotionModifier<Value: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let motion: Motion
    let value: Value

    func body(content: Content) -> some View {
        content.animation(motion.animation(reduceMotion: reduceMotion), value: value)
    }
}

extension View {
    /// `.animation(_:value:)` using a motion token, honouring Reduce Motion.
    func animation<Value: Equatable>(_ motion: Motion, value: Value) -> some View {
        modifier(MotionModifier(motion: motion, value: value))
    }
}
