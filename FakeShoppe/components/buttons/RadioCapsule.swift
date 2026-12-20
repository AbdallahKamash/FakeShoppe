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
        Capsule()
            .frame(width: 200, height: 40)
            .foregroundStyle(isSelected ? Color.asb : Color.asg)
            .overlay {
                Text(text)
                    .font(.raleway(15).weight(.medium))
                    .foregroundStyle(isSelected ? Color.apb : Color.primary)
            }
            .overlay(alignment: .trailing) {
                Circle()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(Color.invertedPrimary)
                    .overlay {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle.fill")
                            .resizable()
                            .frame(width: 20, height: 20)
                            .foregroundStyle(isSelected ? Color.apb : Color.apg)
                    }
                    .padding(.trailing, 9)
            }
            .animation(.bouncy, value: isSelected)
    }
}
