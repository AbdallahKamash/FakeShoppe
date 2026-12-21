//
//  AccountStores.swift
//  FakeShoppe
//

import SwiftUI

/// The session, the profile and the flows across both, made together by
/// `AppEnvironment.makeAccountStores()` and injected together.
struct AccountStores {
    let session: SessionStore
    let profiles: ProfileStore
    let coordinator: AuthCoordinator
}

extension View {
    func environment(_ stores: AccountStores) -> some View {
        environment(stores.session)
            .environment(stores.profiles)
            .environment(stores.coordinator)
    }
}
