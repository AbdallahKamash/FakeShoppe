//
//  VariantPicker.swift
//  FakeShoppe
//

import SwiftUI

/// Colour and size choices. Sold-out ones stay visible, struck through and disabled,
/// so people see the product does come in their size.
struct VariantPicker: View {
    @Binding var selection: VariantSelection

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            if selection.asksForColor {
                group(String(localized: "Colour"), chosen: selection.color) {
                    ForEach(selection.colors, id: \.self) { color in
                        VariantChip(title: color, isOn: selection.color == color,
                                    isAvailable: selection.isAvailable(color: color),
                                    swatch: ColorFamily(colorName: color).swatch) {
                            selection.color = selection.color == color ? nil : color
                        }
                    }
                }
            }
            if selection.asksForSize {
                group(String(localized: "Size"), chosen: selection.size) {
                    ForEach(selection.sizes, id: \.self) { size in
                        VariantChip(title: size, isOn: selection.size == size,
                                    isAvailable: selection.isAvailable(size: size)) {
                            selection.size = selection.size == size ? nil : size
                        }
                    }
                }
            }
            if let left = selection.chosenStock, left > 0, left <= 5 {
                Label("Only \(left) left", systemImage: "exclamationmark.circle")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.warning)
            }
        }
    }

    private func group(_ title: String, chosen: String?, @ViewBuilder chips: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(chosen.map { "\(title): \($0)" } ?? title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.textPrimary)
                .accessibilityAddTraits(.isHeader)
            ChipFlow { chips() }
        }
    }
}

/// One size or colour.
private struct VariantChip: View {
    let title: String
    let isOn: Bool
    let isAvailable: Bool
    var swatch: Color?
    let action: () -> Void

    var body: some View {
        Button { withMotion(.quick) { action() } } label: {
            HStack(spacing: Spacing.xs) {
                if let swatch {
                    Circle().fill(swatch)
                        .overlay { Circle().strokeBorder(Color.hairline) }
                        .frame(width: 18, height: 18)
                        .accessibilityIgnoresInvertColors()
                }
                Text(title).strikethrough(!isAvailable)
            }
            .font(.callout.weight(.semibold))
            .padding(.horizontal, Spacing.md)
            .frame(minWidth: 48, minHeight: 44)
            .foregroundStyle(!isAvailable ? Color.textSecondary : isOn ? Color.brand : Color.textPrimary)
            .background(isOn ? Color.brandSoft : Color.surface, in: RoundedRectangle(Radius.md))
            .overlay { RoundedRectangle(Radius.md).strokeBorder(isOn ? Color.brand : Color.hairline, lineWidth: isOn ? 2 : 1) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isAvailable && !isOn)
        .accessibilityLabel(isAvailable ? title : String(localized: "\(title), sold out"))
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: isOn) { _, isOn in isOn }
    }
}
