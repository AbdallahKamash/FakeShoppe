//
//  EmptyStateView.swift
//  FakeShoppe
//

import SwiftUI

/// Nothing to show yet: an icon, a title, a sentence and an optional action.
/// Wraps `ContentUnavailableView` so empty states look the same everywhere.
struct EmptyStateView: View {
    let title: String
    let systemImage: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        ContentUnavailableView {
            Label {
                Text(title).font(.section)
            } icon: {
                Image(systemName: systemImage).foregroundStyle(Color.brand)
            }
        } description: {
            Text(message)
                .foregroundStyle(Color.textSecondary)
        } actions: {
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.primary)
                    .frame(maxWidth: 320)
            }
        }
        .frame(maxHeight: .infinity)
    }
}
