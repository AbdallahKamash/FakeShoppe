//
//  CircleButton.swift
//  FakeShoppe
//

import SwiftUI

struct CircleButton: View {
    @Environment(\.toast) private var toast
    let icon: String
    /// Spoken by VoiceOver, and used in the "coming soon" message.
    let label: String
    var action: (() -> Void)? = nil

    var body: some View {
        Button {
            if let action { action() } else { toast.comingSoon(label) }
        } label: {
            Circle().frame(width: 35, height: 35).foregroundStyle(Color.surfaceSunken).overlay {
                Image(systemName: icon).font(.system(size: 15)).foregroundStyle(Color.brand)
            }
            // The circle stays 35 pt; the tappable area is 44 pt.
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
