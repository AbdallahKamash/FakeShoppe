//
//  Profile.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import Foundation

struct Profile: Codable, Hashable, Equatable {
    let id: String
    let name: String
    let email: String
    let image: String?
    let firstTime: Bool
    let verified: Bool
}

/// The first word of a full name, capitalised ("ada lovelace" → "Ada").
/// Splits on any whitespace, so tabs, newlines and repeated spaces are handled.
func firstName(_ sentence: String) -> String {
    let words = sentence.split(whereSeparator: \.isWhitespace)
    guard let first = words.first else { return "" }
    return first.prefix(1).uppercased() + first.dropFirst()
}

/// The last word of a full name, capitalised ("ada lovelace" → "Lovelace").
func lastName(_ sentence: String) -> String {
    let words = sentence.split(whereSeparator: \.isWhitespace)
    guard let last = words.last else { return "" }
    return last.prefix(1).uppercased() + last.dropFirst()
}
