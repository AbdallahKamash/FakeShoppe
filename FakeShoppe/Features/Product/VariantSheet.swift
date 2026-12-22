//
//  VariantSheet.swift
//  FakeShoppe
//

import SwiftUI
import os

/// Asks for a size and colour, for adding from a card or moving from the wishlist.
struct VariantSheet: View {
    let item: Item
    let actionTitle: String
    let onChoose: (ItemVariant) -> Void

    @Environment(ShopServices.self) private var services
    @Environment(\.dismiss) private var dismiss
    @State private var selection: VariantSelection

    init(item: Item, actionTitle: String, onChoose: @escaping (ItemVariant) -> Void) {
        self.item = item
        self.actionTitle = actionTitle
        self.onChoose = onChoose
        _selection = State(initialValue: VariantSelection(stock: Catalog.details(of: item.id).variants))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    ProductRow(item: item)
                    VariantPicker(selection: $selection, category: item.category)
                }
                .padding(Spacing.lg)
            }
            .background(Color.ground)
            .safeAreaInset(edge: .bottom) {
                Button(selection.missing ?? actionTitle) {
                    guard let variant = selection.variant else { return }
                    onChoose(variant)
                    dismiss()
                }
                .buttonStyle(.primary)
                .disabled(selection.variant == nil)
                .padding(Spacing.lg)
                .background(.bar)
            }
            .navigationTitle("Choose Options")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .task {
            if let latest = await VariantSelection.latestStock(of: item.id, from: services.catalog) {
                selection.stock = latest
            }
        }
    }
}

extension VariantSelection {
    /// The server's stock, or nil when it can't be reached: the bundled numbers then stay,
    /// and the order itself checks stock again.
    @MainActor
    static func latestStock(of itemID: String, from service: any CatalogService) async -> [VariantStock]? {
        do {
            let latest = try await service.variants(of: itemID)
            return latest.isEmpty ? nil : latest
        } catch {
            Logger.app.error("Loading stock failed: \(String(describing: error), privacy: .public)")
            return nil
        }
    }
}
