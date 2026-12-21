//
//  PreviewSupport.swift
//  FakeShoppe
//

#if DEBUG
import SwiftUI

extension View {
    /// Injects the stores screens expect (Router, the account stores, ShopStore) and toast
    /// support. The services are in-memory fakes, so previews never reach the network.
    func previewEnvironment() -> some View {
        environment(Router())
            .environment(AppEnvironment.inMemory().makeAccountStores())
            .environment(ShopStore(defaults: UserDefaults(suiteName: "previews") ?? .standard))
            .addGlobalToastSupport()
    }
}
#endif
