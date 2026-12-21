//
//  ToastAction.swift
//  FakeShoppe
//

import SwiftUI

/// An optional button on a toast, e.g. "Undo" or "View Bag".
struct ToastAction {
    let title: String
    let handler: @MainActor () -> Void
}
