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

    /// Longer when there's a button to reach, and much longer for people who reach it step by step.
    @MainActor
    var duration: Duration {
        var seconds = action == nil ? 3.0 : 5.0
        if UIAccessibility.isVoiceOverRunning || UIAccessibility.isSwitchControlRunning { seconds = action == nil ? 6 : 20 }
        return .seconds(seconds)
    }
}
