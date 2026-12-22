//
//  String+Words.swift
//  FakeShoppe
//

import Foundation

nonisolated extension String {
    /// Whether one of the words starts with `text`: "Bucket Hat" has "hat", "that" hasn't.
    func hasWord(startingWith text: String) -> Bool {
        var rest = startIndex..<endIndex
        while let found = range(of: text, options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], range: rest) {
            if found.lowerBound == startIndex { return true }
            let before = self[index(before: found.lowerBound)]
            if !before.isLetter, !before.isNumber { return true }
            rest = index(after: found.lowerBound)..<endIndex
        }
        return false
    }
}
