//
//  PreviewSupport.swift
//  FakeShoppe
//

#if DEBUG
import SwiftUI

extension View {
    /// Injects the environment objects screens expect (Router, AuthManager) and
    /// toast support, so #Previews don't crash on a missing environment object.
    func previewEnvironment() -> some View {
        environment(Router())
            .environment(AuthManager(auth: InMemoryAuthService(), profiles: InMemoryProfileService()))
            .environment(ShopStore(defaults: UserDefaults(suiteName: "previews") ?? .standard))
            .addGlobalToastSupport()
    }
}
#endif
