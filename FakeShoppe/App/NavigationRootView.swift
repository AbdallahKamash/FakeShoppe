//
//  NavigationRootView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

/// When any of these change, the bag may have something to send.
private nonisolated struct SyncMoment: Hashable {
    let isOnline: Bool
    let isActive: Bool
    let userID: String?
}

struct NavigationRootView: View {
    @Environment(Router.self) var router
    @Environment(SessionStore.self) private var session
    @Environment(ProfileStore.self) private var profileStore
    @Environment(AuthCoordinator.self) private var auth
    @Environment(ShopStore.self) private var shop
    @Environment(OrderStore.self) private var orders
    @State private var didFinishAuthCheck = false
    /// Whether the network is reachable, for the offline banner over the tabs.
    @Environment(\.scenePhase) private var scenePhase
    @State private var connectivity = ConnectivityStore.forLaunch()
    /// The tab open when the app was last left, restored on a warm launch. App-wide
    /// rather than per window: iOS drops window state when the app is force-quit.
    @AppStorage(Appearance.key) private var appearance = Appearance.system
    @AppStorage("lastTab") private var lastTab = HomeTab.shop.rawValue
    /// Whether the app was left while browsing without an account.
    @AppStorage("isGuest") private var isGuest = false
    /// Each tab's history, restored with the tab. Kept for the same reason as `lastTab`.
    @AppStorage("tabPaths") private var savedTabPaths = Data()
    /// The Search tab's text, so a relaunch shows the same results.
    @AppStorage("searchQuery") private var savedSearchQuery = ""
    
    /// The screen at the top of the sign-in area.
    @ViewBuilder
    private func screen(for root: AppRoot) -> some View {
        switch root {
        case .start: StartView()
        case .welcome: WelcomeView()
        // Shown without this stack (see `app`); listed so the switch is complete.
        case .homepage: HomepageView()
        }
    }

    /// A screen pushed in the sign-in area.
    @ViewBuilder
    private func screen(for route: AuthRoute) -> some View {
        switch route {
        case .signIn: SignInView()
        case .createAccount: CreateAccountView()
        case .forgotPassword(let email): ForgotPasswordView(email: email)
        case .resetPassword: ResetPasswordView()
        case .verifyEmail: VerifyEmailView()
        }
    }

    /// Whether a pushed screen hides the system back button (and with it, edge-swipe back).
    /// Only Reset Password does: its Cancel ends the recovery session, which plain back would skip.
    private func hidesBackButton(_ route: AuthRoute) -> Bool {
        route == .resetPassword
    }

    var body: some View {
        #if DEBUG
        // `-DebugScreen gallery` opens the design-system gallery instead of the app.
        if DebugLaunch.screen == "gallery" {
            DesignSystemGalleryView()
        } else {
            app
        }
        #else
        app
        #endif
    }

    @ViewBuilder
    private var app: some View {
        @Bindable var router = router
        Group {
            if !didFinishAuthCheck {
                LaunchView()
            } else if router.root == .homepage {
                // Each tab holds its own stack, so pushed screens keep the tab bar.
                HomepageView()
                    // Only over the tabs: the shop works offline from saved data,
                    // but signing in needs the network, so "showing saved items"
                    // wouldn't be true on those screens.
                    .offlineBanner(isOffline: !connectivity.isOnline)
            } else {
                NavigationStack(path: $router.authPath) {
                    screen(for: router.root)
                        .navigationBarBackButtonHidden(true)
                        .navigationDestination(for: AuthRoute.self) { route in
                            screen(for: route)
                                .navigationBarBackButtonHidden(hidesBackButton(route))
                        }
                }
            }
        }
        .tint(Color.brand)
        .preferredColorScheme(appearance.colorScheme)
        .environment(connectivity)
        .environment(\.isOnline, connectivity.isOnline)
        .onAppear { connectivity.start() }
        // Sends bag and wishlist changes made offline once the network, or the app, is back.
        .task(id: SyncMoment(isOnline: connectivity.isOnline, isActive: scenePhase == .active, userID: session.currentUser?.id)) {
            guard connectivity.isOnline, scenePhase == .active, let userId = session.currentUser?.id else { return }
            await shop.sync(userId: userId)
            await orders.load()
        }
        // The session is shared by every window (iPad, iPhone Duo): signing out in one
        // sends the others back to Start too, instead of leaving them in the shop.
        .onChange(of: session.authState) { _, state in
            guard didFinishAuthCheck, DebugLaunch.screen == nil,
                  state == .unauthenticated, router.root == .homepage else { return }
            router.replaceWith(.start)
        }
        .onChange(of: session.pendingPasswordRecovery, initial: true) { _, pending in
            guard pending else { return }
            router.whenReady {
                // Another window may have handled it already.
                guard session.pendingPasswordRecovery else { return }
                // Idempotent: the recovery event and the link handler can both set the flag.
                router.showOnTopOfRoot(.resetPassword)
                session.pendingPasswordRecovery = false
            }
        }
        .task {
            // Debug builds only: open a screen with demo data (screenshots, UI tests).
            if let debugScreen = DebugLaunch.screen,
               DebugLaunch.prepare(debugScreen, router: router, profiles: profileStore, shop: shop) {
                didFinishAuthCheck = true
                router.markReady()
                // The seeded bag goes to the fake server, which prices orders from it.
                if let userId = session.currentUser?.id { await shop.sync(userId: userId) }
                return
            }

            await session.refresh()

            guard case .authenticated = session.authState else {
                if isGuest {
                    router.replaceWith(.homepage)
                    restoreSavedPlace()
                } else {
                    forgetSavedPlace()
                }
                finishLaunch()
                return
            }
            // A stored session goes straight to the Shop with the saved profile and the
            // last tab; the server check runs behind it.
            profileStore.restoreStored(for: session.currentUser)
            router.replaceWith(.homepage)
            restoreSavedPlace()
            finishLaunch()

            let checkedUser = session.currentUser
            switch await auth.validateStoredSession() {
            case .valid, .unreachable:
                // When unreachable (offline, weak network), trust the stored session
                // and the cached profile rather than signing the user out.
                break
            case .invalid:
                // Signed out elsewhere or the account was deleted: end the stale session,
                // unless an email link signed someone else in while the check ran.
                guard session.currentUser == checkedUser else { break }
                await auth.signOut()
                forgetSavedPlace()
                router.replaceWith(.start)
            }
        }
        .onChange(of: router.root) { _, root in
            guard DebugLaunch.screen == nil else { return }
            isGuest = root == .homepage && session.currentUser == nil
        }
        .onChange(of: router.selectedTab) { _, tab in lastTab = tab.rawValue }
        .onChange(of: router.searchQuery) { _, query in savedSearchQuery = query }
        .onChange(of: router.tabPaths) { _, paths in
            savedTabPaths = (try? JSONEncoder().encode(paths)) ?? Data()
        }
    }

    /// Reopens the tab and the screens the app was left on. A saved history that no
    /// longer decodes, or a product no longer in the catalog, is dropped rather than shown.
    private func restoreSavedPlace() {
        if let tab = HomeTab(rawValue: lastTab) { router.selectedTab = tab }
        router.searchQuery = savedSearchQuery
        guard let paths = try? JSONDecoder().decode(TabPaths.self, from: savedTabPaths) else { return }
        router.tabPaths = paths.filtered { route in
            route.isRestorable { shop.catalog.item(id: $0) != nil }
        }
    }

    /// Signed out: the next account starts on the Shop with no history.
    private func forgetSavedPlace() {
        lastTab = HomeTab.shop.rawValue
        savedTabPaths = Data()
        savedSearchQuery = ""
    }

    private func finishLaunch() {
        withMotion(.quick) {
            didFinishAuthCheck = true
        }
        router.markReady()
    }
}
