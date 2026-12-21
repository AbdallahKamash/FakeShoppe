//
//  FormErrorText.swift
//  FakeShoppe
//

import SwiftUI

/// An error about the whole form rather than one field (no network, too many
/// tries), shown just above the button that failed. Announced to VoiceOver.
struct FormErrorText: View {
    let message: String

    var body: some View {
        Label {
            Text(message).fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "exclamationmark.circle.fill")
        }
        .font(.subheadline)
        .foregroundStyle(Color.danger)
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { AccessibilityNotification.Announcement(message).post() }
        .onChange(of: message) { _, new in AccessibilityNotification.Announcement(new).post() }
    }
}
