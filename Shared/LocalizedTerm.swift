//
//  LocalizedTerm.swift
//  FakeShoppe
//

import Foundation

nonisolated extension String {
    /// A word from the shop's data (a category, a colour, a collection's title) in the
    /// shopper's language, or as it is when there is no translation. The words are kept by hand
    /// in `Localizable.xcstrings`, since the compiler can't see them. The data keeps its own
    /// spelling: filters, links and the server go by it.
    var localizedTerm: String { String(localized: String.LocalizationValue(self)) }
}
