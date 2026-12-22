//
//  DiscardButton.swift
//  FakeShoppe
//

import SwiftUI

/// The button that closes a form. Asks first when something was typed, so a slip of the
/// finger never costs it. Give the sheet `interactiveDismissDisabled` with the same condition.
struct DiscardButton: View {
    let title: LocalizedStringKey
    var systemImage: String?
    let hasChanges: Bool
    @State private var isAsking = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button(role: .cancel) {
            if hasChanges { isAsking = true } else { dismiss() }
        } label: {
            if let systemImage { Label(title, systemImage: systemImage) } else { Text(title) }
        }
        .confirmationDialog("Discard what you entered?", isPresented: $isAsking, titleVisibility: .visible) {
            Button("Discard", role: .destructive) { dismiss() }
            Button("Keep Editing", role: .cancel) {}
        }
    }
}
