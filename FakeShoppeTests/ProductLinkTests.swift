//
//  ProductLinkTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Product share link")
struct ProductLinkTests {
    @Test func buildsTheProductDeepLink() {
        #expect(ProductLink.url(for: "item1")?.absoluteString == "fakeshoppe://product/item1")
    }

    @Test func usesTheItemsId() throws {
        let item = try #require(Catalog.all.first)
        let url = try #require(ProductLink.url(for: item))
        #expect(url.scheme == "fakeshoppe")
        #expect(url.host == "product")
        #expect(url.pathComponents == ["/", item.id])
    }

    @Test func everyCatalogItemGetsALink() {
        for item in Catalog.all {
            #expect(ProductLink.url(for: item) != nil, "No link for \(item.id)")
        }
    }

    @Test func emptyIdHasNoLink() {
        #expect(ProductLink.url(for: "") == nil)
    }

    // Awkward ids must still give one valid path part that decodes back to the id.
    @Test(arguments: ["summer sale", "a/b", "café", "50%off", "x?y#z"])
    func awkwardIdsAreEncoded(id: String) throws {
        let url = try #require(ProductLink.url(for: id))
        #expect(url.scheme == "fakeshoppe")
        #expect(url.host == "product")
        let path = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.percentEncodedPath)
        #expect(path.dropFirst().contains("/") == false)
        #expect(path.dropFirst().removingPercentEncoding == id)
    }
}
