//
//  Profile.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import Foundation

nonisolated struct Profile: Codable, Hashable, Equatable, Sendable {
    let id: String
    let name: String
    let email: String
    let image: String?
    let firstTime: Bool
    let verified: Bool

    /// No profile loaded.
    static let empty = Profile(id: "", name: "", email: "", image: nil, firstTime: true, verified: false)

    /// A copy without the base64 photo, for saving on the device.
    var withoutImage: Profile {
        Profile(id: id, name: name, email: email, image: nil, firstTime: firstTime, verified: verified)
    }
}

/// The first word of a full name, capitalised ("ada lovelace" → "Ada").
/// Splits on any whitespace, so tabs, newlines and repeated spaces are handled.
nonisolated func firstName(_ sentence: String) -> String {
    let words = sentence.split(whereSeparator: \.isWhitespace)
    guard let first = words.first else { return "" }
    return first.prefix(1).uppercased() + first.dropFirst()
}

/// The last word of a full name, capitalised ("ada lovelace" → "Lovelace").
nonisolated func lastName(_ sentence: String) -> String {
    let words = sentence.split(whereSeparator: \.isWhitespace)
    guard let last = words.last else { return "" }
    return last.prefix(1).uppercased() + last.dropFirst()
}
