//
//  CountryField.swift
//  FakeShoppe
//

import SwiftUI

/// The country of an address: a row that opens a searchable list. A sheet of its own rather
/// than a pushed picker, which does nothing inside checkout's typed navigation path.
struct CountryField: View {
    @Binding var code: String
    @State private var isChoosing = false

    static let all: [(code: String, name: String)] = Locale.Region.isoRegions
        .filter { $0.subRegions.isEmpty && $0.identifier.count == 2 && $0.identifier.allSatisfy(\.isLetter) }
        .compactMap { region in Locale.current.localizedString(forRegionCode: region.identifier).map { (region.identifier, $0) } }
        .sorted { $0.1.localizedStandardCompare($1.1) == .orderedAscending }

    private var name: String { Locale.current.localizedString(forRegionCode: code) ?? code }

    var body: some View {
        Button { isChoosing = true } label: {
            AdaptiveRow {
                Text("Country or region").frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: Spacing.xs) {
                    Text(name)
                    Image(systemName: "chevron.up.chevron.down").font(.footnote)
                }
                .foregroundStyle(Color.textSecondary)
            }
            .foregroundStyle(Color.textPrimary)
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Color.surface, in: RoundedRectangle(Radius.md))
            .overlay { RoundedRectangle(Radius.md).strokeBorder(Color.fieldOutline) }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Country or region")
        .accessibilityValue(name)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { isChoosing = true }
        .sheet(isPresented: $isChoosing) { CountryList(code: $code) }
    }
}

private struct CountryList: View {
    @Binding var code: String
    @State private var search = ""
    @Environment(\.dismiss) private var dismiss

    private var shown: [(code: String, name: String)] {
        search.isEmpty ? CountryField.all : CountryField.all.filter { $0.name.localizedStandardContains(search) }
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroller in
                List(shown, id: \.code) { country in
                    Button {
                        code = country.code
                        dismiss()
                    } label: {
                        HStack {
                            Text(country.name).foregroundStyle(Color.textPrimary)
                            Spacer()
                            if country.code == code { Image(systemName: "checkmark").foregroundStyle(Color.brand) }
                        }
                    }
                    .accessibilityAddTraits(country.code == code ? .isSelected : [])
                    .listRowBackground(Color.surface)
                }
                .onAppear { scroller.scrollTo(code, anchor: .center) }
            }
            .scrollContentBackground(.hidden)
            .background(Color.ground)
            .overlay { if shown.isEmpty { ContentUnavailableView.search(text: search) } }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Country or region")
            .navigationTitle("Country or region")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", role: .cancel) { dismiss() } }
            }
        }
    }
}

#Preview {
    @Previewable @State var code = "JO"
    CountryField(code: $code).padding()
}
