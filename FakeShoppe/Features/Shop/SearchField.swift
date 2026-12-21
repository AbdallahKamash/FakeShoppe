//
//  SearchField.swift
//  FakeShoppe
//

import SwiftUI

struct SearchField: View {
    @Environment(\.toast) private var toast
    @EnvironmentObject private var router: Router
    @State private var query = ""

    var body: some View {
        HStack {
            TextField("Search", text: $query).font(.callout.weight(.semibold))
                .padding(.vertical, 8)
                .padding(.horizontal, 15)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .onSubmit {
                    let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    router.search(for: trimmed)
                    query = ""
                }
            
            Button {
                toast.comingSoon("Search by photo")
            } label: {
                Image(systemName: "camera")
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Search by photo")
            .padding(.trailing, 2)
        }
        .background(
            RoundedRectangle(Radius.xl)
                .fill(Color.surfaceSunken)
        )
        .frame(maxWidth: .infinity)
        .padding(.trailing)
    }
}
