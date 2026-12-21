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
        manager?.show(message, type: type, action: action)
    }
}
