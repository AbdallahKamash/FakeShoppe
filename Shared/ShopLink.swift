//
//  ShopLink.swift
//  FakeShoppe
//

import Foundation

/// The links widgets, Siri and controls open the app with; `DeepLink` reads them.
nonisolated enum ShopLink {
    static let bag = URL(string: "fakeshoppe://bag")!
    static let scan = URL(string: "fakeshoppe://scan")!
    static let sale = URL(string: "fakeshoppe://sale")!
    static let shop = URL(string: "fakeshoppe://shop")!

    static func product(_ id: String) -> URL { place("product", id) }
    static func order(_ id: UUID) -> URL { place("order", id.uuidString) }

    static func search(_ text: String) -> URL {
        URL(string: "fakeshoppe://search")!.appending(queryItems: [URLQueryItem(name: "q", value: text)])
    }

    private static func place(_ host: String, _ value: String) -> URL {
        URL(string: "fakeshoppe://\(host)")!.appending(path: value)
    }
}
