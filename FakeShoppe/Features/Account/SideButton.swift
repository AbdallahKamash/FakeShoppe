//
//  SideButton.swift
//  FakeShoppe
//

import SwiftUI

struct SideButton: View {
    @Environment(\.toast) private var toast
    let title: String
    let size: CGFloat
    /// What the button opens, e.g. "All categories"; used for VoiceOver and the "coming soon" message.
    var destination: String = ""
    var action: (() -> Void)? = nil
    
    var body: some View {
        Button {
            if let action { action() } else { toast.comingSoon(destination.isEmpty ? title : destination) }
        } label: {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Image(systemName: "arrow.forward.circle.fill").font(.title).foregroundStyle(Color.brand)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(destination.isEmpty ? title : "\(title), \(destination)")
        .padding(.trailing)
    }
}
