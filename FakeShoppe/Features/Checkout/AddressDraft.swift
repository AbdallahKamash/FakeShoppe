//
//  AddressDraft.swift
//  FakeShoppe
//

import Foundation

nonisolated enum AddressField: Hashable, Sendable { case name, line1, line2, city, postcode }

/// An address being typed, with what is wrong under each field.
nonisolated struct AddressDraft: Hashable, Sendable {
    var name = ""
    var line1 = ""
    var line2 = ""
    var city = ""
    var postcode = ""
    var country = ShippingAddress.empty.country

    var nameError = ""
    var line1Error = ""
    var cityError = ""
    var postcodeError = ""

    init(name: String = "") {
        self.name = name
    }

    init(_ address: ShippingAddress) {
        name = address.name
        line1 = address.line1
        line2 = address.line2 ?? ""
        city = address.city
        postcode = address.postcode
        country = address.country
    }

    private static func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var address: ShippingAddress {
        let line2 = Self.trimmed(line2)
        return ShippingAddress(name: Self.trimmed(name), line1: Self.trimmed(line1), line2: line2.isEmpty ? nil : line2,
                               city: Self.trimmed(city), postcode: Self.trimmed(postcode), country: country)
    }

    /// Writes an error under every empty field.
    /// - Returns: the first field to fix, or nil when the address is complete.
    mutating func validate() -> AddressField? {
        let address = address
        nameError = address.name.isEmpty ? String(localized: "Enter the name on the parcel.") : ""
        line1Error = address.line1.isEmpty ? String(localized: "Enter the street and number.") : ""
        cityError = address.city.isEmpty ? String(localized: "Enter the city.") : ""
        postcodeError = address.postcode.isEmpty ? String(localized: "Enter the postcode.") : ""
        let checks: [(String, AddressField)] = [(nameError, .name), (line1Error, .line1), (cityError, .city), (postcodeError, .postcode)]
        return checks.first { !$0.0.isEmpty }?.1
    }

    /// Fills in what a suggestion knows, and keeps the name.
    mutating func fill(from place: AddressSuggestion.Place) {
        line1 = place.street
        city = place.city
        postcode = place.postcode
        if let country = place.country { self.country = country }
        line1Error = ""
        if !city.isEmpty { cityError = "" }
        if !postcode.isEmpty { postcodeError = "" }
    }
}

/// A place offered while the street is being typed.
nonisolated struct AddressSuggestion: Hashable, Identifiable, Sendable {
    nonisolated struct Place: Hashable, Sendable {
        var street = ""
        var city = ""
        var postcode = ""
        var country: String?

        init(street: String = "", city: String = "", postcode: String = "", country: String? = nil) {
            self.street = street
            self.city = city
            self.postcode = postcode
            self.country = country
        }

        /// Takes a written address apart ("1 Way, London N1 1AA, United Kingdom").
        init(fullAddress: String, city: String?, country: String?) {
            let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.address.rawValue)
            let range = NSRange(fullAddress.startIndex..., in: fullAddress)
            let parts = detector?.firstMatch(in: fullAddress, range: range)?.addressComponents
            let firstLine = fullAddress.split(whereSeparator: { $0 == "\n" || $0 == "," }).first.map(String.init)
            self.init(street: parts?[.street] ?? firstLine ?? "", city: city ?? parts?[.city] ?? "",
                      postcode: parts?[.zip] ?? "", country: country)
        }
    }

    let title: String
    let subtitle: String
    var id: String { title + subtitle }
}
