//
//  LongButton.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

struct LongButton: View {
    var text = ""
    var fill = true
    var action: () -> Void = { }
    
    var body: some View {
        Button {
            action()
        } label: {
            // minHeight (not a fixed height) lets the button grow with larger text sizes.
            Text(text)
                .font(Font.nunitoSans(fill ? 22 : 15).weight(.regular))
                .foregroundStyle(fill ? Color.invertedPrimary : Color.primary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .frame(maxWidth: .infinity, minHeight: 61)
                .background(
                    RoundedRectangle(cornerRadius: 16).fill(fill ? Color.brandPrimary : .clear)
                )
                .contentShape(RoundedRectangle(cornerRadius: 16))
        }
    }
}

#Preview {
    LongButton(text: "Hello World")
}
