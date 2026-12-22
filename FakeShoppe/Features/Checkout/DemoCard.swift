//
//  DemoCard.swift
//  FakeShoppe
//

import Foundation

/// The demo payment. It only takes the published test card numbers, so a real card can't
/// be used by mistake, and the number never leaves this value: it isn't saved or sent.
nonisolated struct DemoCard: Hashable, Sendable {
    /// Test numbers payment companies publish; no bank ever issued them.
    static let testNumbers: Set<String> = ["4242424242424242", "5555555555554444", "378282246310005"]
    static let example = "4242 4242 4242 4242"

    var number = ""

    private var digits: String { number.filter(\.isNumber) }

    /// The digits in groups of four.
    static func formatted(_ text: String) -> String {
        let digits = Array(text.filter(\.isNumber).prefix(16))
        return stride(from: 0, to: digits.count, by: 4)
            .map { String(digits[$0..<min($0 + 4, digits.count)]) }
            .joined(separator: " ")
    }

    /// The check digit every card number ends with.
    static func passesLuhn(_ text: String) -> Bool {
        let digits = text.compactMap(\.wholeNumberValue)
        guard digits.count >= 12 else { return false }
        let sum = digits.reversed().enumerated().reduce(0) { sum, pair in
            let value = pair.offset.isMultiple(of: 2) ? pair.element : pair.element * 2
            return sum + (value > 9 ? value - 9 : value)
        }
        return sum.isMultiple(of: 10)
    }

    /// What is wrong with the number, or nil when it can be used.
    var problem: String? {
        if digits.isEmpty { return String(localized: "Enter a test card number, or use the demo card.") }
        if !Self.passesLuhn(digits) { return String(localized: "That number isn't complete. Try \(Self.example).") }
        if !Self.testNumbers.contains(digits) { return String(localized: "Only test cards work here. Please don't enter a real card; try \(Self.example).") }
        return nil
    }

    /// What the order remembers: "Demo card 4242".
    var label: String { String(localized: "Demo card \(digits.suffix(4))") }
}
