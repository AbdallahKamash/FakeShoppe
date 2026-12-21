//
//  DeepLink.swift
//  FakeShoppe
//

import Foundation

/// A link that opens the app: the email links Supabase sends back, and links to
/// places in the shop, in either the custom scheme or the web (universal link) form.
///
/// | Link                               | Custom scheme                     | Web (any host)       |
/// |------------------------------------|-----------------------------------|----------------------|
/// | `passwordRecovery`                 | `fakeshoppe://recovery…`          | –                    |
/// | `signupConfirmation`               | `fakeshoppe://signup…`            | –                    |
/// | `product(id:)`                     | `fakeshoppe://product/<id>`       | `https://…/p/<id>`   |
/// | `collection(slug:)`                | `fakeshoppe://collection/<slug>`  | `https://…/c/<slug>` |
/// | `order(id:)`                       | `fakeshoppe://order/<id>`         | `https://…/orders/<id>` |
/// | `bag`                              | `fakeshoppe://bag` (or `cart`)    | –                    |
/// | `search(query:)`                   | `fakeshoppe://search?q=<text>`    | –                    |
enum DeepLink: Equatable {
    /// `FakeShoppe://recovery…` from a password-reset email.
    case passwordRecovery
    /// `FakeShoppe://signup…` from a confirm-your-email message.
    case signupConfirmation
    /// A product page, by item id.
    case product(id: String)
    /// A collection, by slug.
    case collection(slug: String)
    /// An order, by id.
    case order(id: String)
    /// The bag (cart) tab.
    case bag
    /// The Shop's first screen.
    case shop
    /// Everything in the flash sale.
    case sale
    /// The code scanner.
    case scan
    /// The Search tab with `query` filled in. Never empty.
    case search(query: String)

    static let scheme = "fakeshoppe"

    /// Where Supabase sends the user after the email link. Lowercase to match the
    /// Redirect URLs list in Supabase exactly; iOS opens the app whatever the case.
    static let signupRedirect = URL(string: "fakeshoppe://signup")!
    static let recoveryRedirect = URL(string: "fakeshoppe://recovery")!

    /// Whether this link signs the user in through Supabase, rather than opening a
    /// place in the shop. Only these go to `AuthCoordinator.openEmailLink`.
    var isEmailLink: Bool {
        switch self {
        case .passwordRecovery, .signupConfirmation: true
        case .product, .collection, .order, .bag, .shop, .sale, .scan, .search: false
        }
    }

    /// Parses a URL opened by the app, or returns nil for anything it doesn't know.
    /// URL schemes and hosts are case-insensitive and `URL` keeps the case they were
    /// written in (the app registers `FakeShoppe`), so those are compared lowercased.
    /// Ids, slugs and search text keep their case.
    init?(url: URL) {
        switch url.scheme?.lowercased() {
        case Self.scheme:
            guard let link = Self.parseAppLink(url) else { return nil }
            self = link
        case "https":
            // Universal links: any host, so the domain chosen in 6.5 needs no change here.
            guard let link = Self.parseWebLink(url) else { return nil }
            self = link
        default:
            return nil
        }
    }

    /// `fakeshoppe://<host>/<value>`: the host names the place.
    private static func parseAppLink(_ url: URL) -> DeepLink? {
        let path = segments(of: url)
        switch url.host?.lowercased() {
        // The email links carry tokens in the query or fragment; their path is ignored,
        // as before.
        case "recovery": return .passwordRecovery
        case "signup": return .signupConfirmation
        case "product": return single(path).map { .product(id: $0) }
        case "collection": return single(path).map { .collection(slug: $0) }
        case "order": return single(path).map { .order(id: $0) }
        case "bag", "cart": return path.isEmpty ? .bag : nil
        case "shop": return path.isEmpty ? .shop : nil
        case "sale": return path.isEmpty ? .sale : nil
        case "scan": return path.isEmpty ? .scan : nil
        case "search":
            guard path.isEmpty else { return nil }
            let text = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first { $0.name == "q" }?.value?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            // Nothing to search for is treated as a broken link rather than an empty search.
            return text.isEmpty ? nil : .search(query: text)
        default: return nil
        }
    }

    /// `https://<any host>/<p|c|orders>/<value>`: the first path segment names the place.
    private static func parseWebLink(_ url: URL) -> DeepLink? {
        let path = segments(of: url)
        guard path.count == 2 else { return nil }
        let value = path[1]
        switch path[0].lowercased() {
        case "p": return .product(id: value)
        case "c": return .collection(slug: value)
        case "orders": return .order(id: value)
        default: return nil
        }
    }

    /// The URL's path split into its parts, percent-decoded, without the leading "/"
    /// or empty parts (so a trailing slash makes no difference).
    private static func segments(of url: URL) -> [String] {
        url.pathComponents.filter { $0 != "/" && !$0.isEmpty }
    }

    /// The one value in `path`, or nil if there is none or more than one.
    private static func single(_ path: [String]) -> String? {
        path.count == 1 ? path[0] : nil
    }
}
