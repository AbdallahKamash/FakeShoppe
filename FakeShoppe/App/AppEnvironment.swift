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
/// - `demo()` is `inMemory()` set up for the offline Demo configuration.
///
/// Built once at app start; the stores it makes are what views read from the environment.
struct AppEnvironment {
    let auth: any AuthService
    let profiles: any ProfileService
    let avatars: any AvatarService
    let bag: any BagService
    let promotions: any PromotionService
    let catalog: any CatalogService
    /// Where the stores keep their files.
    let storageDirectory: URL
    /// Where older versions kept app data, moved into files once; nil skips the move.
    let legacyDefaults: UserDefaults?

    static func live() -> AppEnvironment {
        let client = SupabaseClientProvider.makeClient()
        return AppEnvironment(auth: SupabaseAuthService(client: client),
                              profiles: SupabaseProfileService(client: client),
                              avatars: SupabaseAvatarService(client: client),
                              bag: SupabaseBagService(client: client),
                              promotions: SupabasePromotionService(client: client),
                              catalog: SupabaseCatalogService(client: client),
                              storageDirectory: CodableFile<Profile>.defaultDirectory,
                              legacyDefaults: .standard)
    }

    /// Fakes, with files in a temporary folder, so the real app data is never read or changed.
    static func inMemory(auth: InMemoryAuthService = InMemoryAuthService(),
                         profiles: InMemoryProfileService = InMemoryProfileService(),
                         avatars: InMemoryAvatarService = InMemoryAvatarService(),
                         bag: InMemoryBagService = InMemoryBagService(),
                         promotions: InMemoryPromotionService = InMemoryPromotionService(),
                         catalog: BundledCatalogService = BundledCatalogService()) -> AppEnvironment {
        auth.onUserSaved = { [weak profiles] user in profiles?.mirror(user) }
        return AppEnvironment(auth: auth, profiles: profiles, avatars: avatars, bag: bag, promotions: promotions,
                       catalog: catalog,
                       storageDirectory: URL.temporaryDirectory.appending(path: "FakeShoppe-\(UUID().uuidString)"),
                       legacyDefaults: nil)
    }

    /// An offline demo: fakes where signing up needs no email confirmation, so
    /// anyone can create an account and shop with no network.
    static func demo() -> AppEnvironment {
        let auth = InMemoryAuthService()
        auth.requiresEmailConfirmation = false
        return inMemory(auth: auth)
    }

    /// Picks the environment for this build: the Demo configuration runs offline;
    /// otherwise live, except Debug launches with `-DebugScreen`, which use fakes.
    static func forLaunch() -> AppEnvironment {
        #if DEMO
        demo()
        #else
        DebugLaunch.screen == nil ? live() : inMemory()
        #endif
    }

    /// The account stores, wired together.
    func makeAccountStores() -> AccountStores {
        let session = SessionStore(service: auth)
        let profileStore = ProfileStore(service: profiles, avatars: avatars, directory: storageDirectory, legacyDefaults: legacyDefaults)
        return AccountStores(session: session, profiles: profileStore,
                             coordinator: AuthCoordinator(session: session, profiles: profileStore))
    }

    func makeFlashSaleStore() -> FlashSaleStore {
        FlashSaleStore(service: promotions)
    }

    func makeServices(cacheDirectory: URL? = nil) -> ShopServices {
        ShopServices(catalog: catalog, cacheDirectory: cacheDirectory ?? storageDirectory)
    }

    func makeShopStore() -> ShopStore {
        ShopStore(catalog: .demo, bagService: bag, directory: storageDirectory, legacyDefaults: legacyDefaults)
    }
}
