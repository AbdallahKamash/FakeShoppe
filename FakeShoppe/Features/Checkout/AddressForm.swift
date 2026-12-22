//
//  AddressForm.swift
//  FakeShoppe
//

import SwiftUI

/// The fields of an address. AutoFill can fill them all in one tap; typing a street
/// offers matching addresses.
struct AddressForm: View {
    @Binding var draft: AddressDraft
    var focus: FocusState<AddressField?>.Binding

    @State private var search = AddressSearch()

    private static let countries: [(code: String, name: String)] = Locale.Region.isoRegions
        .filter { $0.subRegions.isEmpty && $0.identifier.count == 2 && $0.identifier.allSatisfy(\.isLetter) }
        .compactMap { region in Locale.current.localizedString(forRegionCode: region.identifier).map { (region.identifier, $0) } }
        .sorted { $0.1.localizedStandardCompare($1.1) == .orderedAscending }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            FormField(label: String(localized: "Full name"), text: $draft.name, kind: .name, error: $draft.nameError, focus: focus, field: .name)
                .submitLabel(.next)
                .onSubmit { focus.wrappedValue = .line1 }
            VStack(alignment: .leading, spacing: Spacing.sm) {
                FormField(label: String(localized: "Street and number"), text: $draft.line1, kind: .name, contentType: .streetAddressLine1,
                          error: $draft.line1Error, focus: focus, field: .line1)
                    .submitLabel(.next)
                    .onSubmit { focus.wrappedValue = .line2 }
                if focus.wrappedValue == .line1 { suggestions }
            }
            FormField(label: String(localized: "Flat, floor or company (optional)"), text: $draft.line2, kind: .name, contentType: .streetAddressLine2,
                      error: .constant(""), focus: focus, field: .line2)
                .submitLabel(.next)
                .onSubmit { focus.wrappedValue = .city }
            FormField(label: String(localized: "City"), text: $draft.city, kind: .name, contentType: .addressCity, error: $draft.cityError,
                      focus: focus, field: .city)
                .submitLabel(.next)
                .onSubmit { focus.wrappedValue = .postcode }
            FormField(label: String(localized: "Postcode"), text: $draft.postcode, kind: .name, contentType: .postalCode, keyboard: .numbersAndPunctuation,
                      error: $draft.postcodeError, focus: focus, field: .postcode)
                .submitLabel(.done)
            country
        }
        .onChange(of: draft.line1) { _, text in
            // Only what is typed, not what AutoFill or a suggestion filled in.
            if focus.wrappedValue == .line1 { search.search(for: text) }
        }
    }

    private var country: some View {
        Picker("Country or region", selection: $draft.country) {
            ForEach(Self.countries, id: \.code) { Text($0.name).tag($0.code) }
        }
        .pickerStyle(.navigationLink)
        .buttonStyle(.plain)
        .foregroundStyle(Color.textPrimary)
        .padding(.horizontal, Spacing.md)
        .frame(minHeight: 50)
        .background(Color.surface, in: RoundedRectangle(Radius.md))
        .overlay { RoundedRectangle(Radius.md).strokeBorder(Color.hairline) }
    }

    @ViewBuilder
    private var suggestions: some View {
        if !search.suggestions.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(search.suggestions) { suggestion in
                    Button {
                        Task {
                            if let place = await search.place(for: suggestion) { draft.fill(from: place) }
                            focus.wrappedValue = .line2
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: Spacing.xxs) {
                            Text(suggestion.title).foregroundStyle(Color.textPrimary)
                            if !suggestion.subtitle.isEmpty {
                                Text(suggestion.subtitle).font(.footnote).foregroundStyle(Color.textSecondary)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .padding(.horizontal, Spacing.md)
                        .padding(.vertical, Spacing.xs)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                    .accessibilityHint("Fills in this address")
                    if suggestion != search.suggestions.last { Divider().padding(.leading, Spacing.md) }
                }
            }
            .background(Color.surface, in: RoundedRectangle(Radius.md))
        }
    }
}
