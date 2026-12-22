//
//  ErrorStateView.swift
//  FakeShoppe
//

import SwiftUI

/// Something failed to load: what happened and a Retry button.
struct ErrorStateView: View {
    var title = String(localized: "Couldn't load this")
    let message: String
    let retry: () async -> Void

    @State private var isRetrying = false

    var body: some View {
        ContentUnavailableView {
            Label {
                Text(title).font(.section)
            } icon: {
                Image(systemName: "wifi.exclamationmark").foregroundStyle(Color.danger)
            }
        } description: {
            Text(message)
                .foregroundStyle(Color.textSecondary)
        } actions: {
            Button("Try Again") {
                Task {
                    isRetrying = true
                    await retry()
                    isRetrying = false
                }
            }
            .buttonStyle(.secondary)
            .isLoading(isRetrying)
            .frame(maxWidth: 320)
        }
        .frame(maxHeight: .infinity)
        .onAppear { AccessibilityNotification.Announcement("\(title). \(message)").post() }
    }
}
