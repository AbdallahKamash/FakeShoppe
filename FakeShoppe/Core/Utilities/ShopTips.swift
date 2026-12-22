//
//  ShopTips.swift
//  FakeShoppe
//

import SwiftUI
import TipKit

/// Pointers to things that are easy to miss. TipKit shows at most one a day, and never one
/// again after it was closed or its feature was used.
enum ShopTips {
    static func configure() {
        #if DEBUG
        // `-DebugTips YES` shows them at once, to look at them.
        if UserDefaults.standard.bool(forKey: "DebugTips") { Tips.showAllTipsForTesting() }
        // Otherwise pictures and UI tests must look the same on every launch.
        else if DebugLaunch.screen != nil { return }
        #endif
        try? Tips.configure([.displayFrequency(.daily)])
    }

    struct SearchLikeYouTalk: Tip {
        var title: Text { Text("Search the way you'd say it") }
        var message: Text? { Text("Try \u{201C}navy hoodie under 60\u{201D} or \u{201C}shoes size 42\u{201D}.").foregroundStyle(Color("textSecondary")) }
        var image: Image? { Image(systemName: "text.magnifyingglass") }
    }

    struct Scan: Tip {
        var title: Text { Text("Have the product at hand?") }
        var message: Text? { Text("Scan its code to open it here.").foregroundStyle(Color("textSecondary")) }
        var image: Image? { Image(systemName: "barcode.viewfinder") }
    }

    /// Shown above orders that are on their way.
    struct Widgets: Tip {
        var title: Text { Text("Keep your order in sight") }
        var message: Text? { Text("Touch and hold the Home Screen, tap Edit, then Add Widget, and look for FakeShoppe.").foregroundStyle(Color("textSecondary")) }
        var image: Image? { Image(systemName: "widget.small") }
    }
}

extension View {
    /// Tips in the shop's own colours.
    func shopTipStyle() -> some View {
        tipBackground(Color.surface)
            .tipImageStyle(Color.brand)
            .tipCornerRadius(Radius.lg)
    }
}
