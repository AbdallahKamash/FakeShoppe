//
//  RadioCapsule.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import SwiftUI

struct RadioCapsule: View {
    var text: String
    var isSelected: Bool
    var onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            capsule
        }
        .buttonStyle(.plain)
        .accessibilityLabel(text)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var capsule: some View {
        // Sized by its text (with minimums), so it grows with larger text sizes.
        Text(text)
            .font(.raleway(15).weight(.medium))
            .foregroundStyle(isSelected ? Color.brand : Color.primary)
            .padding(.horizontal, 44)
            .frame(minWidth: 200, minHeight: 44)
            .background(Capsule().fill(isSelected ? Color.brandSoft : Color.surfaceSunken))
            .contentShape(Capsule())
            .overlay(alignment: .trailing) {
                Circle()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(Color.surface)
                    .overlay {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle.fill")
                            .resizable()
                            .frame(width: 20, height: 20)
                            .foregroundStyle(isSelected ? Color.brand : Color.textSecondary)
                    }
                    .padding(.trailing, 9)
            }
            .animation(Motion.quick, value: isSelected)
    }
}
