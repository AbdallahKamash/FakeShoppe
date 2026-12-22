//
//  ToastView.swift
//  FakeShoppe
//

import SwiftUI

struct ToastView: View {
    let data: ToastData
    let onAction: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.md) {
            Image(systemName: data.type.iconName)
                .font(.title3)
                .foregroundStyle(data.type.tint)
                .accessibilityHidden(true)

            AdaptiveRow(spacing: Spacing.md) {
                Text(data.message)
                    .font(.subheadline)
                    .foregroundStyle(Color.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)

                if let action = data.action {
                    Button(action.title, action: onAction)
                        .font(.subheadline.weight(.semibold))
                        .buttonStyle(.link)
                }
            }
        }
        .padding(.horizontal, Spacing.lg)
        .padding(.vertical, Spacing.md)
        .background(Color.surface, in: RoundedRectangle(Radius.xl))
        .overlay { RoundedRectangle(Radius.xl).strokeBorder(Color.hairline, lineWidth: 1) }
        .floatingShadow()
        .accessibilityElement(children: .combine)
    }
}
