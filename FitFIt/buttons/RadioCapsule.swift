//
//  RadioCapsule.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import SwiftUI

struct RadioCapsule: View {
    var text: String
    var isSelected: Bool
    var onTap: () -> Void
    
    var body: some View {
        Capsule()
            .frame(width: 200, height: 40)
            .foregroundStyle(isSelected ? Color.blueIce : Color.grayLight6)
            .overlay {
                Text(text)
                    .font(.raleway(15).weight(.medium))
                    .foregroundStyle(isSelected ? Color.bluePure : .black)
            }
            .overlay(alignment: .trailing) {
                Circle()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(.white)
                    .overlay {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle.fill")
                            .resizable()
                            .frame(width: 20, height: 20)
                            .foregroundStyle(isSelected ? Color.bluePure : Color.grayMedium3)
                    }
                    .padding(.trailing, 9)
            }
            .onTapGesture { onTap() }
            .animation(.bouncy, value: isSelected)
    }
}
