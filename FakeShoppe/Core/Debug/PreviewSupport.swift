//
//  PreviewSupport.swift
//  FakeShoppe
//

import SwiftUI

extension View {
    /// Not limited to Debug: Release builds compile `#Preview` bodies too.
    ///
    /// Injects the stores screens expect (Router, the account stores, ShopStore) and toast
    /// support. The services are in-memory fakes, so previews never reach the network.
    func previewEnvironment() -> some View {
        let environment = AppEnvironment.inMemory()
        return self.environment(Router())
            .environment(environment.makeAccountStores())
            .environment(environment.makeShopStore())
            .addGlobalToastSupport()
    }
}
