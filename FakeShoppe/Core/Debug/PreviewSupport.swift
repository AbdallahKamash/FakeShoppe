//
//  PreviewSupport.swift
//  FakeShoppe
//

#if DEBUG
import SwiftUI

extension View {
    /// Injects the environment objects screens expect (Router, AuthManager) and
    /// toast support, so #Previews don't crash on a missing EnvironmentObject.
    func previewEnvironment() -> some View {
        environmentObject(Router())
            .environmentObject(AuthManager())
            .environment(ShopStore(defaults: UserDefaults(suiteName: "previews") ?? .standard))
            .addGlobalToastSupport()
    }
}
#endif
