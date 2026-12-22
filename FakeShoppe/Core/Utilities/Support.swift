//
//  Support.swift
//  FakeShoppe
//

import Foundation

nonisolated enum Support {
    /// A reserved example address until the shop has a domain (step 6.5), so no real
    /// inbox gets mail from a demo.
    static let email = "help@fakeshoppe.example"

    static func mailURL(subject: String, body: String? = nil) -> URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = email
        components.queryItems = [URLQueryItem(name: "subject", value: subject)]
        if let body { components.queryItems?.append(URLQueryItem(name: "body", value: body)) }
        return components.url
    }
}
