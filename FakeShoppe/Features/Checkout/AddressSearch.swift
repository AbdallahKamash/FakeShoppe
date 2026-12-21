//
//  AddressSearch.swift
//  FakeShoppe
//

import Foundation
import MapKit
import Observation
import os

/// Suggests addresses from Apple Maps while a street is being typed.
@Observable
final class AddressSearch: NSObject, MKLocalSearchCompleterDelegate {
    private(set) var suggestions: [AddressSuggestion] = []

    @ObservationIgnored private let completer = MKLocalSearchCompleter()
    @ObservationIgnored private var completions: [AddressSuggestion.ID: MKLocalSearchCompletion] = [:]
    /// The text a suggestion just filled in, which shouldn't be looked up again.
    @ObservationIgnored private var filledText: String?

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = .address
    }

    func search(for text: String) {
        guard text.count >= 4, text != filledText else {
            clear()
            return
        }
        completer.queryFragment = text
    }

    func clear() {
        completer.cancel()
        suggestions = []
    }

    /// Looks up a suggestion's full address; nil when Maps can't be reached.
    func place(for suggestion: AddressSuggestion) async -> AddressSuggestion.Place? {
        guard let completion = completions[suggestion.id] else { return nil }
        clear()
        do {
            let response = try await MKLocalSearch(request: MKLocalSearch.Request(completion: completion)).start()
            guard let item = response.mapItems.first,
                  let full = item.addressRepresentations?.fullAddress(includingRegion: true, singleLine: false) else { return nil }
            let place = AddressSuggestion.Place(fullAddress: full, city: item.addressRepresentations?.cityName,
                                                country: item.addressRepresentations?.region?.identifier)
            filledText = place.street
            return place
        } catch {
            Logger.app.error("Looking up an address failed: \(String(describing: error), privacy: .private)")
            return nil
        }
    }

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        let results = completer.results.prefix(4).map { ($0, AddressSuggestion(title: $0.title, subtitle: $0.subtitle)) }
        completions = Dictionary(results.map { ($0.1.id, $0.0) }, uniquingKeysWith: { first, _ in first })
        suggestions = results.map(\.1)
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) {
        // Suggestions are a help, not a need: the fields still work without them.
        suggestions = []
    }
}
