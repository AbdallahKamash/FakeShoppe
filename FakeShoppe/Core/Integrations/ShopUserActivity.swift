//
//  ShopUserActivity.swift
//  FakeShoppe
//

import CoreSpotlight
import SwiftUI

/// What the user is looking at, for Handoff and Siri suggestions. A web address joins it
/// once the shop has a domain (step 6.5).
nonisolated enum ShopUserActivity {
    static let viewProduct = "com.kamash.FakeShoppe.viewProduct"
    static let viewOrder = "com.kamash.FakeShoppe.viewOrder"
    private static let linkKey = "link"

    static func fill(_ activity: NSUserActivity, title: String, link: URL, isPublicProduct: Bool) {
        activity.title = title
        activity.userInfo = [linkKey: link.absoluteString]
        activity.requiredUserInfoKeys = [linkKey]
        activity.targetContentIdentifier = link.absoluteString
        activity.isEligibleForHandoff = true
        // An order is private and is already in Spotlight through `SpotlightIndex`.
        activity.isEligibleForPrediction = isPublicProduct
    }

    /// The link in a continued activity: a Spotlight result or a screen handed over.
    static func link(in activity: NSUserActivity) -> URL? {
        let key = activity.activityType == CSSearchableItemActionType ? CSSearchableItemActivityIdentifier : linkKey
        return (activity.userInfo?[key] as? String).flatMap(URL.init(string:))
    }
}

extension View {
    /// Opens whatever Spotlight or another device hands over.
    func onShopActivity(perform open: @escaping (URL) -> Void) -> some View {
        let handle: (NSUserActivity) -> Void = { activity in
            if let link = ShopUserActivity.link(in: activity) { open(link) }
        }
        return onContinueUserActivity(CSSearchableItemActionType, perform: handle)
            .onContinueUserActivity(ShopUserActivity.viewProduct, perform: handle)
            .onContinueUserActivity(ShopUserActivity.viewOrder, perform: handle)
    }
}
