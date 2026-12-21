//
//  ToastData.swift
//  FakeShoppe
//

import SwiftUI

struct ToastData: Identifiable {
    let id = UUID()
    let message: String
    let type: ToastType
    var action: ToastAction? = nil

    /// Longer when there's a button to reach, and longer still for VoiceOver users.
    @MainActor
    var duration: Duration {
        var seconds = action == nil ? 3.0 : 5.0
        if UIAccessibility.isVoiceOverRunning { seconds += 3 }
        return .seconds(seconds)
    }
}
