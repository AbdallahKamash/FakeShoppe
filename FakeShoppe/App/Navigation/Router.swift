//
//  Router.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

/// Where the app is. Two areas with separate stacks: the sign-in area (`authPath`)
/// and the homepage, where each tab keeps its own history (`tabPaths`). Routes are
/// typed per area, so `push(.signIn)` can only reach the sign-in stack and
/// `push(.product(id:))` only a tab's stack.
@MainActor
@Observable
final class Router {
    var root: AppRoot = .start
    /// Screens pushed in the sign-in area, as data: equatable, testable and Codable.
    var authPath: [AuthRoute] = []
    /// Each tab's history on the homepage.
    var tabPaths = TabPaths()
    /// The selected tab on the homepage.
    var selectedTab: HomeTab = .shop
    /// The Search tab's query; set by other screens to open a search.
    var searchQuery = ""
    /// Whether the code scanner is open over the Search tab.
    var isScanning = false

    /// False until the launch auth check has picked the root screen.
    private(set) var isReady = false
    private var actionsWhenReady: [() -> Void] = []

    /// Runs `action` now, or once the launch check is done. Used for navigation
    /// triggered by an email link, so a cold launch can't override it.
    func whenReady(_ action: @escaping () -> Void) {
        if isReady {
            action()
        } else {
            actionsWhenReady.append(action)
        }
    }

    /// Called by the root view when the launch check has finished.
    func markReady() {
        guard !isReady else { return }
        isReady = true
        let actions = actionsWhenReady
        actionsWhenReady = []
        actions.forEach { $0() }
    }

    // MARK: Sign-in area

    func push(_ route: AuthRoute) {
        authPath.append(route)
    }

    /// Shows `route` directly on top of the sign-in area's root, in one change (no
    /// pop-then-push delay). Safe to call more than once: it never stacks a second copy.
    /// From the homepage (a recovery link while signed in), it moves to the sign-in area.
    func showOnTopOfRoot(_ route: AuthRoute) {
        if root == .homepage { root = .start }
        authPath = [route]
    }

    /// Where a guest was when they went to sign in, to bring them back there afterwards.
    private(set) var tabAfterSignIn: HomeTab?

    /// Moves a guest from the shop to `route` in the sign-in area.
    func signIn(with route: AuthRoute, returningTo tab: HomeTab) {
        replaceWith(.start)
        tabAfterSignIn = tab
        authPath = [route]
    }

    /// Makes `root` the whole app, with nothing pushed in either area. Signing in or out
    /// clears every tab's history and the search, so one account never sees another's.
    func replaceWith(_ root: AppRoot) {
        self.root = root
        authPath = []
        tabPaths = TabPaths()
        searchQuery = ""
        if root == .homepage {
            selectedTab = tabAfterSignIn ?? .shop
            tabAfterSignIn = nil
        }
    }

    // MARK: Homepage tabs

    /// Pushes `route` on the selected tab's stack.
    func push(_ route: TabRoute) {
        tabPaths[selectedTab].append(route)
    }

    /// The card each open product page came from, for the zoom transition. Not navigation
    /// state: a restored page has none and slides in as usual.
    @ObservationIgnored private(set) var zoomSources: [String: String] = [:]

    /// Opens a product from a card, remembering the card so the page can zoom out of it.
    func openProduct(_ id: String, from source: String) {
        zoomSources[id] = source
        push(.product(id: id))
    }

    /// How many times each tab was asked to scroll its first screen to the top.
    /// Screens watch their tab's count (see `scrollsToTop(on:)`); only changes matter.
    private(set) var scrollToTopRequests: [HomeTab: Int] = [:]

    /// Selects `tab`, keeping its history. Selecting the tab that is already open
    /// goes back to its first screen, and on that first screen scrolls to the top,
    /// as tab bars do across iOS.
    func select(_ tab: HomeTab) {
        if tab == selectedTab {
            if tabPaths[tab].isEmpty {
                scrollToTopRequests[tab, default: 0] += 1
            } else {
                tabPaths[tab] = []
            }
        } else {
            selectedTab = tab
        }
    }

    /// Opens `tab` on its first screen, for buttons such as Go to Cart or Start
    /// shopping. The tab bar uses `select`, which keeps the tab's history instead.
    func showTab(_ tab: HomeTab) {
        tabPaths[tab] = []
        selectedTab = tab
    }

    /// Opens the Search tab with `query` filled in, on its results rather than a pushed screen.
    func search(for query: String) {
        searchQuery = query
        tabPaths.search = []
        selectedTab = .search
    }

    // MARK: Deep links

    /// Opens the place a shop link points to. Call it inside `whenReady`: on a cold
    /// launch the stored session and the saved place are restored before the router is
    /// ready, so checking `root` here (not when the URL arrives) sees the real state,
    /// and the link wins over the restored place.
    ///
    /// Signed out (or still on Welcome) shop links are ignored: the shop isn't showing,
    /// and switching to it would skip the sign-in flow. Email links (sign-up, recovery)
    /// are handled by `AuthCoordinator`, not here.
    /// - Parameter isKnownProduct: whether a product id is in the catalog. An unknown
    ///   id opens the Shop tab without pushing a page that would only say "not found".
    func open(_ link: DeepLink, isKnownProduct: (String) -> Bool = { _ in true }) {
        guard root == .homepage else { return }
        switch link {
        case .product(let id):
            // From the Shop's first screen, so opening several links doesn't stack pages.
            showTab(.shop)
            if isKnownProduct(id) {
                push(.product(id: id))
            }
        case .collection(let slug):
            showTab(.shop)
            // An unknown collection opens the Shop alone rather than an empty grid.
            if let collection = Catalog.collections.first(where: { $0.slug == slug }) {
                push(.products(.collection(slug: slug, title: collection.title)))
            }
        case .order(let id):
            showTab(.profile)
            // Anything that isn't an order's id opens the list instead.
            push(UUID(uuidString: id).map(TabRoute.order(id:)) ?? .orders)
        case .bag:
            showTab(.cart)
        case .shop:
            showTab(.shop)
        case .sale:
            showTab(.shop)
            push(.products(.flashSale))
        case .scan:
            search(for: "")
            isScanning = true
        case .search(let query):
            search(for: query)
        case .passwordRecovery, .signupConfirmation:
            break
        }
    }

    // MARK: Either area

    /// Goes back one screen in the area that is showing.
    func pop() {
        if root == .homepage {
            _ = tabPaths[selectedTab].popLast()
        } else {
            _ = authPath.popLast()
        }
    }

    /// Goes back to the first screen of the area that is showing (the selected tab, on the homepage).
    func reset() {
        if root == .homepage {
            tabPaths[selectedTab] = []
        } else {
            authPath = []
        }
    }
}
