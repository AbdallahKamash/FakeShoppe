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

func firstName(_ sentence: String) -> String {
    let words = sentence.split(separator: " ")
    guard let first = words.first else { return "" }
    return first.prefix(1).uppercased() + first.dropFirst()
}

func lastName(_ sentence: String) -> String {
    let words = sentence.split(separator: " ")
    guard let last = words.last else { return "" }
    return last.prefix(1).uppercased() + last.dropFirst()
}
