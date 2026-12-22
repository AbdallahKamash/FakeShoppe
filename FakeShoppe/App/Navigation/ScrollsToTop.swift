//
//  ScrollsToTop.swift
//  FakeShoppe
//

import SwiftUI

extension View {
    /// Scrolls this scroll view or list back to the top when `tab` is tapped again
    /// while its first screen is showing. Apply it to the scroll view itself: a
    /// position set on a parent doesn't reach a scroll view inside it.
    func scrollsToTop(on tab: HomeTab) -> some View {
        modifier(ScrollsToTop(tab: tab))
    }
}

/// Marks a List's first section as the place `scrollsToTop(on:)` scrolls to.
enum ScrollTop {
    static let id = "scroll-top"
}

private struct ScrollsToTop: ViewModifier {
    let tab: HomeTab
    @Environment(Router.self) private var router
    @State private var position = ScrollPosition(edge: .top)

    func body(content: Content) -> some View {
        // A scroll view follows `position`; a List ignores it, so it scrolls to its
        // first section instead, marked with `.id(ScrollTop.id)`.
        ScrollViewReader { proxy in
            content
                .scrollPosition($position)
                .onChange(of: router.scrollToTopRequests[tab]) {
                    withMotion(.standard) {
                        position.scrollTo(edge: .top)
                        proxy.scrollTo(ScrollTop.id, anchor: .top)
                    }
                }
        }
    }
}
