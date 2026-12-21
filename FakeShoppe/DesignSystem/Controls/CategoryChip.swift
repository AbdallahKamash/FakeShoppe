//
//  CategoryChip.swift
//  FakeShoppe
//

import SwiftUI

/// A choice chip that toggles on and off, with a tick when on.
struct CategoryChip: View {
    let title: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xs) {
                if isOn {
                    Image(systemName: "checkmark")
                        .font(.subheadline.weight(.bold))
                        .transition(.scale.combined(with: .opacity))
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
        .sensoryFeedback(.selection, trigger: isOn)
    }
}
