//
//  CapsuleButton.swift
//  FakeShoppe
//

import SwiftUI

/// A CapsuleText that acts as a button (shows "coming soon" until its screen exists).
struct CapsuleButton: View {
    @Environment(\.toast) private var toast
    let title: String
    var fill: Bool = false
    var notif: Bool = false
    var action: (() -> Void)? = nil

    var body: some View {
        Button {
            if let action { action() } else { toast.comingSoon(title) }
        } label: {
            CapsuleText(title: title, fill: fill, notif: notif)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(notif ? "New updates" : "")
    }
}
