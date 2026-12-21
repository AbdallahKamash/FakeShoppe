//
//  Toast.swift
//  FakeShoppe
//

import SwiftUI

extension EnvironmentValues {
    @Entry var toast = ShowToastAction()
}

extension View {
    /// Shows `manager`'s toasts over this view and makes `@Environment(\.toast)` post to it.
    /// The app owns one manager; previews get a fresh one by default.
    func addGlobalToastSupport(_ manager: ToastManager = ToastManager()) -> some View {
        modifier(GlobalToastModifier(manager: manager))
    }
}

#Preview {
    let manager = ToastManager()
    Color.ground
        .ignoresSafeArea()
        .addGlobalToastSupport(manager)
        .onAppear {
            manager.show("Added Denim Shirt to your Bag.", type: .success,
                         action: ToastAction(title: "View Bag") {})
            manager.show("You're offline.", type: .error)
        }
}
