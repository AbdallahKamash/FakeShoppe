//
//  ShowToastAction.swift
//  FakeShoppe
//

import SwiftUI

/// Shows a toast from a view: `@Environment(\.toast) private var toast`, then
/// `toast("Saved", type: .success)`.
@MainActor
struct ShowToastAction {
    var manager: ToastManager?

    func callAsFunction(_ message: String, type: ToastType = .info, action: ToastAction? = nil) {
        (manager ?? .shared).show(message, type: type, action: action)
    }

    /// Feedback for controls whose feature isn't built yet. Every caller is
    /// scheduled for removal (docs/redesign/inventory.md).
    func comingSoon(_ feature: String) {
        callAsFunction("\(feature) is coming soon.")
    }
}
