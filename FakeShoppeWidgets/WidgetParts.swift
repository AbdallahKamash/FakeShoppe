//
//  WidgetParts.swift
//  FakeShoppe
//

import SwiftUI
import WidgetKit

/// A product photo the app left in the shared folder, or a quiet bag until there is one.
struct ProductPhoto: View {
    let id: String

    var body: some View {
        if let url = SharedStore.group?.photoURL(of: id), let image = UIImage(contentsOfFile: url.path(percentEncoded: false)) {
            Color.surfaceSunken.overlay { Image(uiImage: image).resizable().widgetAccentedRenderingMode(.desaturated).scaledToFill() }.clipped()
        } else {
            Color.surfaceSunken.overlay { Image(systemName: "tshirt").font(.title2).foregroundStyle(Color.brand) }
        }
    }
}

/// Five steps, filled up to where the order is.
struct StepBar: View {
    let step: Int
    var done = Color.onBrand
    var rest = Color.onBrand.opacity(0.3)

    var body: some View {
        HStack(spacing: Spacing.xs) {
            ForEach(1...DeliveryProgress.stepCount, id: \.self) { index in
                Capsule().fill(index <= step ? done : rest).frame(height: 6)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Step \(step) of \(DeliveryProgress.stepCount)")
    }
}
