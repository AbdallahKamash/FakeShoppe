//
//  AdaptiveLayoutTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@Suite("Adaptive layout")
struct AdaptiveLayoutTests {
    private let spacing: CGFloat = 12

    private func columns(_ width: CGFloat, accessibility: Bool = false) -> Int {
        AdaptiveColumns.count(width: width,
                              minimumItemWidth: AdaptiveColumns.minimumItemWidth(isAccessibilitySize: accessibility),
                              spacing: spacing)
    }

    // MARK: Grid columns (widths are the grid's own, after 16 pt padding each side)

    @Test func phoneInPortraitGetsTwoColumns() {
        #expect(columns(343) == 2)  // 375 pt wide
        #expect(columns(361) == 2)  // 393 pt wide
        #expect(columns(408) == 2)  // 440 pt wide
    }

    @Test func widerSpaceGetsMoreColumns() {
        #expect(columns(475) == 3)  // iPad split view at half width (507 pt)
        #expect(columns(760) == 4)  // landscape iPhone, inside the safe area
        #expect(columns(992) == 6)  // full-width iPad in portrait (1024 pt)
        #expect(columns(1334) == 8) // full-width iPad in landscape (1366 pt)
    }

    @Test func narrowestSplitViewStillShowsEveryItem() {
        // iPad split view at a third (320 pt): one full-width column, never zero.
        #expect(columns(288) == 1)
        #expect(columns(0) == 1)
        #expect(columns(-10) == 1)
    }

    @Test func accessibilityTextSizesUseFewerColumns() {
        #expect(columns(343, accessibility: true) == 1)
        #expect(columns(408, accessibility: true) == 1)
        #expect(columns(992, accessibility: true) == 3)
        #expect(columns(992, accessibility: true) < columns(992))
    }

    @Test func zeroMinimumWidthDoesNotDivideByZero() {
        #expect(AdaptiveColumns.count(width: 400, minimumItemWidth: 0, spacing: 0) == 1)
    }

    // MARK: Product page

    @Test func productPageStacksOnNarrowWidths() {
        #expect(!ProductDetailLayout.isSideBySide(width: 0))
        #expect(!ProductDetailLayout.isSideBySide(width: 393))  // portrait iPhone
        #expect(!ProductDetailLayout.isSideBySide(width: 507))  // iPad half width
    }

    @Test func productPageGoesSideBySideOnWideWidths() {
        #expect(ProductDetailLayout.isSideBySide(width: 790))   // landscape iPhone
        #expect(ProductDetailLayout.isSideBySide(width: 1024))  // full-width iPad
    }

    // MARK: Cart badge

    @Test func cartBadgeReadsAsItems() {
        #expect(CartBadge.accessibilityValue(count: 0) == "")
        #expect(CartBadge.accessibilityValue(count: 1) == "1 item")
        #expect(CartBadge.accessibilityValue(count: 3) == "3 items")
    }
}
