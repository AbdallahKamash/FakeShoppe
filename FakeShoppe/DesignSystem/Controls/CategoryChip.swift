//
//  CategoryChip.swift
//  FakeShoppe
//

import SwiftUI

/// A choice chip that toggles on and off, with a tick when on.
struct CategoryChip: View {
    let title: String
    let isOn: Bool
    /// A colour dot before the name, for colour choices.
    var swatch: Color? = nil
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(title: String, isOn: Bool, swatch: Color? = nil, action: @escaping () -> Void) {
        self.title = title
        self.isOn = isOn
        self.swatch = swatch
        self.action = action
    }

    var body: some View {
        Button { withMotion(.quick) { action() } } label: {
            HStack(spacing: Spacing.xs) {
                if isOn {
                    Image(systemName: "checkmark")
                        .font(.subheadline.weight(.bold))
                        .transition(reduceMotion ? .opacity : .scale.combined(with: .opacity))
                }
                if let swatch {
                    Circle().fill(swatch)
                        .overlay { Circle().strokeBorder(Color.hairline) }
                        .frame(width: 18, height: 18)
                        .accessibilityIgnoresInvertColors()
                }
                Text(title)
            }
            .font(.body.weight(.semibold))
            .padding(.horizontal, Spacing.lg)
            .frame(minHeight: 44)
            .foregroundStyle(isOn ? Color.brand : Color.textPrimary)
            .background(isOn ? Color.brandSoft : Color.surface, in: Capsule())
            .overlay { Capsule().strokeBorder(isOn ? Color.brand : Color.hairline, lineWidth: isOn ? 2 : 1) }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        // Only the chip that turns on: a switch changes two at once.
        .sensoryFeedback(.selection, trigger: isOn) { _, isOn in isOn }
    }
}
