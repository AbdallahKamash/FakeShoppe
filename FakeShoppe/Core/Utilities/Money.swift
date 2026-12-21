//
//  Money.swift
//  FakeShoppe
//

import Foundation

/// Money is whole cents everywhere it is added up, so totals match the server to the cent.
nonisolated enum Money {
    static let currencyCode = "USD"

    /// Cents as text for the shopper's locale, e.g. "$19.99".
    static func text(_ cents: Int) -> String {
        (Double(cents) / 100).formatted(.currency(code: currencyCode))
    }
}
