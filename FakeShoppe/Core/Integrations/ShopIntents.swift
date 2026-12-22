//
//  ShopIntents.swift
//  FakeShoppe
//

import AppIntents
import Foundation

nonisolated struct ProductEntity: AppEntity, Identifiable {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Product"
    static let defaultQuery = ProductEntityQuery()

    let id: String
    let name: String
    let detail: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)", subtitle: "\(detail)") }
}

nonisolated struct ProductEntityQuery: EntityStringQuery {
    @MainActor private static func entity(_ item: Item) -> ProductEntity {
        ProductEntity(id: item.id, name: item.name, detail: "\(item.category) · \(item.priceText)")
    }

    func entities(for identifiers: [String]) async throws -> [ProductEntity] {
        await MainActor.run { identifiers.compactMap(Catalog.item(id:)).map(Self.entity) }
    }

    func entities(matching string: String) async throws -> [ProductEntity] {
        await MainActor.run { Catalog.all.filter { $0.name.localizedStandardContains(string) }.map(Self.entity) }
    }

    func suggestedEntities() async throws -> [ProductEntity] {
        await MainActor.run { Catalog.newItems.map(Self.entity) }
    }
}

struct OpenProductIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Product"
    static let description = IntentDescription("Opens a product's page.")
    static let openAppWhenRun = true
    @Parameter(title: "Product") var product: ProductEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        LinkInbox.shared.deliver(ShopLink.product(product.id))
        return .result()
    }
}

struct SearchProductsIntent: AppIntent {
    static let title: LocalizedStringResource = "Search Products"
    static let description = IntentDescription("Searches the shop.")
    static let openAppWhenRun = true
    @Parameter(title: "Search for", requestValueDialog: "What are you looking for?") var text: String

    @MainActor
    func perform() async throws -> some IntentResult {
        LinkInbox.shared.deliver(ShopLink.search(text))
        return .result()
    }
}

/// Answers without opening the app, from what the widgets know.
struct TrackOrderIntent: AppIntent {
    static let title: LocalizedStringResource = "Track My Order"
    static let description = IntentDescription("Tells you where your latest order is.")
    /// Not read out on a locked phone.
    static let authenticationPolicy = IntentAuthenticationPolicy.requiresLocalDeviceAuthentication

    nonisolated static func answer(for delivery: WidgetSnapshot.Delivery?) -> String {
        guard let delivery else { return String(localized: "You have no order on its way.") }
        return String(localized: "Order \(delivery.number): \(delivery.progress.title). \(delivery.progress.detail).")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        .result(dialog: "\(Self.answer(for: SharedStore.group?.snapshot.delivery))")
    }
}

struct FakeShoppeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: TrackOrderIntent(), phrases: ["Track my \(.applicationName) order", "Where is my \(.applicationName) order"],
                    shortTitle: "Track Order", systemImageName: "shippingbox")
        AppShortcut(intent: OpenBagIntent(), phrases: ["Show my \(.applicationName) bag", "Open my bag in \(.applicationName)"],
                    shortTitle: "View Bag", systemImageName: "bag")
        AppShortcut(intent: SearchProductsIntent(), phrases: ["Search \(.applicationName)", "Find something in \(.applicationName)"],
                    shortTitle: "Search", systemImageName: "magnifyingglass")
        AppShortcut(intent: OpenProductIntent(), phrases: ["Open \(\.$product) in \(.applicationName)", "Open a product in \(.applicationName)"],
                    shortTitle: "Open Product", systemImageName: "tshirt")
        AppShortcut(intent: ScanCodeIntent(), phrases: ["Scan a code with \(.applicationName)"],
                    shortTitle: "Scan Code", systemImageName: "barcode.viewfinder")
    }
}
