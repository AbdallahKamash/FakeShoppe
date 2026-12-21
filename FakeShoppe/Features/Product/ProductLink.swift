//
//  ProductLink.swift
//  FakeShoppe
//

import Foundation

/// Builds the link the share sheet sends for a product.
///
/// It uses the app's own scheme, `fakeshoppe://product/<id>`, the shape
/// `DeepLink` parses back into a product page. It is built here rather than in
/// `DeepLink` so sharing doesn't depend on how links are parsed. Once universal
/// links exist (plan step 6.5) this should switch to an https URL, which is
/// also what Messages needs to show a rich link card.
nonisolated enum ProductLink {
    static let scheme = "fakeshoppe"
    static let host = "product"

    /// The product's link. Built with `URLComponents` so an id with spaces or
    /// other awkward characters is percent-encoded instead of giving a broken URL.
    /// A slash in the id is encoded too, so the id always stays one path part.
    static func url(for id: String) -> URL? {
        guard !id.isEmpty, let segment = encodedSegment(id) else { return nil }
        var components = URLComponents()
        components.scheme = scheme
        components.host = host
        components.percentEncodedPath = "/" + segment
        return components.url
    }

    static func url(for item: Item) -> URL? {
        url(for: item.id)
    }

    /// The URL "unreserved" characters, ASCII only. `CharacterSet.alphanumerics`
    /// would let non-ASCII letters through unencoded, and `URLComponents` traps
    /// on a percent-encoded path that isn't valid.
    private static let unreserved = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
    )

    /// Percent-encodes one path segment: everything outside the unreserved set.
    private static func encodedSegment(_ text: String) -> String? {
        text.addingPercentEncoding(withAllowedCharacters: unreserved)
    }
}
