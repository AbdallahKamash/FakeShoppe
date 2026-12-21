//
//  AppEnvironment.swift
//  FakeShoppe
//

import Foundation

/// The app's dependencies: which services the stores talk to.
///
/// - `live()` uses Supabase (the shipping app).
/// - `inMemory()` uses fakes and never touches the network (previews, the
///   debug `-DebugScreen` launches, tests).
///
/// Built once at app start; the stores it makes are what views read from the environment.
struct AppEnvironment {
    let auth: any AuthService
    let profiles: any ProfileService

    static func live() -> AppEnvironment {
        let client = SupabaseClientProvider.makeClient()
        return AppEnvironment(auth: SupabaseAuthService(client: client),
                              profiles: SupabaseProfileService(client: client))
    }

    static func inMemory(auth: InMemoryAuthService = InMemoryAuthService(),
                         profiles: InMemoryProfileService = InMemoryProfileService()) -> AppEnvironment {
        AppEnvironment(auth: auth, profiles: profiles)
    }

    /// Live, except Debug builds launched with `-DebugScreen`, which run offline on fakes.
    static func forLaunch() -> AppEnvironment {
        DebugLaunch.screen == nil ? live() : inMemory()
    }

    /// The account stores, wired together.
    func makeAccountStores() -> AccountStores {
        let session = SessionStore(service: auth)
        let profileStore = ProfileStore(service: profiles)
        return AccountStores(session: session, profiles: profileStore,
                             coordinator: AuthCoordinator(session: session, profiles: profileStore))
    }
}
