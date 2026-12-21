//
//  Toast.swift
//  FakeShoppe
//

import SwiftUI

extension EnvironmentValues {
    @Entry var toast = ShowToastAction()
}

extension View {
    func addGlobalToastSupport() -> some View {
        modifier(GlobalToastModifier())
    }
}

#Preview {
    Color.ground
        .ignoresSafeArea()
        .addGlobalToastSupport()
        .onAppear {
            ToastManager.shared.show("Added Denim Shirt to your Bag.", type: .success,
                                     action: ToastAction(title: "View Bag") {})
            ToastManager.shared.show("You're offline.", type: .error)
        }
}
