//
//  Sticker.swift
//  FakeShoppe
//

import SwiftUI

/// The yellow sticker label: "New in", a sale percentage, the order seal.
/// Always ink on sticker yellow (13.7:1), never used for actions.
struct Sticker: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.sticker)
            .textCase(.uppercase)
            .tracking(0.4)
            .foregroundStyle(Color.ink)
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xxs + 1)
            .background(Color.sticker, in: RoundedRectangle(Radius.sm))
    }
}

#Preview {
    HStack {
        Sticker(text: "New in")
        Sticker(text: "−20%")
    }
    .padding()
}
