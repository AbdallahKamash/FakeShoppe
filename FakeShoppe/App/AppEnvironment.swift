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
    let orders: any OrderService
    let addresses: any AddressService
    let account: any AccountService
    let events: any EventService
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
                              orders: SupabaseOrderService(client: client),
                              addresses: SupabaseAddressService(client: client),
                              account: SupabaseAccountService(client: client),
                              events: SupabaseEventService(client: client),
                              storageDirectory: CodableFile<Profile>.defaultDirectory,
                              legacyDefaults: .standard)
    }

    /// Fakes, with files in a temporary folder, so the real app data is never read or changed.
    static func inMemory(auth: InMemoryAuthService = InMemoryAuthService(),
                         profiles: InMemoryProfileService = InMemoryProfileService(),
                         avatars: InMemoryAvatarService = InMemoryAvatarService(),
                         bag: InMemoryBagService = InMemoryBagService(),
                         promotions: InMemoryPromotionService = InMemoryPromotionService(),
                         catalog: BundledCatalogService = BundledCatalogService(),
                         orders: InMemoryOrderService? = nil,
                         addresses: InMemoryAddressService = InMemoryAddressService(),
                         account: InMemoryAccountService = InMemoryAccountService(),
                         events: InMemoryEventService = InMemoryEventService()) -> AppEnvironment {
        auth.onUserSaved = { [weak profiles] user in profiles?.mirror(user) }
        return AppEnvironment(auth: auth, profiles: profiles, avatars: avatars, bag: bag, promotions: promotions,
                       catalog: catalog,
                       orders: orders ?? InMemoryOrderService(bag: bag, catalog: catalog) { [weak auth] in auth?.sessionUser?.id },
                       addresses: addresses,
                       account: account,
                       events: events,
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
        guard let screen = DebugLaunch.screen else { return live() }
        // The shop's screens open signed in, so checkout and orders can be used too.
        let auth = InMemoryAuthService(sessionUser: DebugLaunch.isShopScreen(screen) ? DebugLaunch.demoUser : nil)
        let environment = inMemory(auth: auth)
        // An account to sign in to. It only exists in this launch's memory.
        auth.addAccount(email: DebugLaunch.demoProfile.email, password: "Str0ng!pass", name: DebugLaunch.demoProfile.name)
        return environment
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
        ShopServices(catalog: catalog, orders: orders, addresses: addresses, account: account, cacheDirectory: cacheDirectory ?? storageDirectory)
    }

    func makeOrderStore() -> OrderStore {
        OrderStore(service: orders, directory: storageDirectory)
    }

    func makeShopStore() -> ShopStore {
        let shop = ShopStore(catalog: .demo, bagService: bag, directory: storageDirectory, legacyDefaults: legacyDefaults)
        let log = EventLog(service: events)
        shop.onEvent = { log.record($0) }
        return shop
    }
}
