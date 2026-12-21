//
//  FakeShoppeWidgetsBundle.swift
//  FakeShoppe
//

import SwiftUI
import WidgetKit

@main
struct FakeShoppeWidgetsBundle: WidgetBundle {
    var body: some Widget {
        FlashSaleWidget()
        OrderWidget()
        PicksWidget()
        WishlistWidget()
        OrderLiveActivity()
        BagControl()
        ScanControl()
    }
}
