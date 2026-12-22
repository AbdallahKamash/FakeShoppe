//
//  ReturningAccountCard.swift
//  FakeShoppe
//

import SwiftUI

/// The last account that signed in on this device, with a "Not you?" button.
struct ReturningAccountCard: View {
    let account: ProfileStore.LastAccount
    let photo: UIImage?
    let notYou: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        AdaptiveRow(spacing: Spacing.md) {
            avatar
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(account.name.isEmpty ? account.email : account.name)
                    .font(.headline)
                    .foregroundStyle(Color.textPrimary)
                if !account.name.isEmpty {
                    Text(account.email)
                        .font(.subheadline)
                        .foregroundStyle(Color.textSecondary)
                }
            }
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            Button("Not you?", action: notYou)
                .font(.subheadline.weight(.semibold))
                .buttonStyle(.link)
                .accessibilityHint("Forgets this account on this device")
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .background(Color.surface, in: RoundedRectangle(Radius.lg))
    }

    @ViewBuilder
    private var avatar: some View {
        Group {
            if let photo {
                Image(uiImage: photo).resizable().scaledToFill().accessibilityIgnoresInvertColors()
            } else {
                Text(initials)
                    .font(.headline)
                    .foregroundStyle(Color.brand)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.brandSoft)
            }
        }
        .frame(width: 44, height: 44)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }

    private var initials: String {
        let letters = account.name.split(separator: " ").prefix(2).compactMap(\.first)
        return letters.isEmpty ? String(account.email.prefix(1)).uppercased() : String(letters).uppercased()
    }
}
