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
            .foregroundStyle(isSelected ? Color.brandPrimary : Color.primary)
            .padding(.horizontal, 44)
            .frame(minWidth: 200, minHeight: 44)
            .background(Capsule().fill(isSelected ? Color.brandSecondary : Color.neutralSubtle))
            .contentShape(Capsule())
            .overlay(alignment: .trailing) {
                Circle()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(Color.invertedPrimary)
                    .overlay {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle.fill")
                            .resizable()
                            .frame(width: 20, height: 20)
                            .foregroundStyle(isSelected ? Color.brandPrimary : Color.neutralStrong)
                    }
                    .padding(.trailing, 9)
            }
            .animation(.bouncy, value: isSelected)
    }
}
