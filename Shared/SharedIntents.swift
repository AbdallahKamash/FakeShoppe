//
//  SharedIntents.swift
//  FakeShoppe
//

import AppIntents
import WidgetKit

/// "Show my FakeShoppe bag": also the Control Center button.
struct OpenBagIntent: AppIntent {
    static let title: LocalizedStringResource = "View Bag"
    static let description = IntentDescription("Opens your bag.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        LinkInbox.shared.deliver(ShopLink.bag)
        return .result()
    }
}

struct ScanCodeIntent: AppIntent {
    static let title: LocalizedStringResource = "Scan a Product Code"
    static let description = IntentDescription("Opens the camera to scan a product code.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        LinkInbox.shared.deliver(ShopLink.scan)
        return .result()
    }
}

/// The heart on the wishlist widget. It runs without the app: the change waits in the
/// shared folder until the app is next open and sends it to the account.
struct ToggleHeartIntent: AppIntent {
    static let title: LocalizedStringResource = "Save or Remove"
    static let isDiscoverable = false

    @Parameter(title: "Product") var productID: String

    init() {}
    init(productID: String) { self.productID = productID }

    func perform() async throws -> some IntentResult {
        if let store = SharedStore.group {
            try store.setHeart(!store.isSaved(productID), of: productID)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetKind.wishlist)
        return .result()
    }
}

nonisolated enum WidgetKind {
    static let sale = "FlashSale", order = "Order", picks = "Picks", wishlist = "Wishlist"
    static let bagControl = "com.kamash.FakeShoppe.bag", scanControl = "com.kamash.FakeShoppe.scan"
}
