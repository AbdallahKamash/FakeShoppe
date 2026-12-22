//
//  VariantSelection.swift
//  FakeShoppe
//

import Foundation

/// Choosing a size and colour. UI-free, so the rules can be tested: a choice only
/// counts when that exact combination exists and is in stock.
nonisolated struct VariantSelection: Hashable, Sendable {
    /// Stock per variant, in the catalog's order.
    var stock: [VariantStock] { didSet { chooseOnlyOptions() } }
    var size: String?
    var color: String?

    init(stock: [VariantStock], size: String? = nil, color: String? = nil) {
        self.stock = stock
        self.size = size
        self.color = color
        chooseOnlyOptions()
    }

    var sizes: [String] { unique(stock.map(\.variant.size)) }
    var colors: [String] { unique(stock.map(\.variant.color)) }

    /// One-size products don't ask.
    var asksForSize: Bool { sizes.count > 1 }
    var asksForColor: Bool { colors.count > 1 }

    /// A size with one option is no question.
    private mutating func chooseOnlyOptions() {
        if sizes.count == 1 { size = sizes[0] }
        if colors.count == 1 { color = colors[0] }
    }

    /// In stock in the chosen colour, or in any colour while none is chosen.
    func isAvailable(size: String) -> Bool {
        stock.contains { $0.variant.size == size && (color == nil || $0.variant.color == color) && $0.stock > 0 }
    }

    func isAvailable(color: String) -> Bool {
        stock.contains { $0.variant.color == color && (size == nil || $0.variant.size == size) && $0.stock > 0 }
    }

    var isSoldOut: Bool { !stock.isEmpty && stock.allSatisfy { $0.stock == 0 } }

    /// The chosen variant, only if it exists and can be bought.
    var variant: ItemVariant? { chosen.flatMap { $0.stock > 0 ? $0.variant : nil } }

    /// How many of the chosen variant are left.
    var chosenStock: Int? { chosen?.stock }

    private var chosen: VariantStock? {
        guard let size, let color else { return nil }
        return stock.first { $0.variant == ItemVariant(size: size, color: color) }
    }

    /// What still has to be chosen, as a prompt; nil when the choice is complete.
    var missing: String? {
        switch (size == nil, color == nil) {
        case (true, true): String(localized: "Choose a size and colour")
        case (true, false): String(localized: "Choose a size")
        case (false, true): String(localized: "Choose a colour")
        case (false, false): variant == nil ? String(localized: "That combination is sold out") : nil
        }
    }

    private func unique(_ values: [String]) -> [String] {
        var seen: Set<String> = []
        return values.filter { seen.insert($0).inserted }
    }
}
