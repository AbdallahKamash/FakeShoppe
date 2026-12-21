//
//  ProductZoom.swift
//  FakeShoppe
//

import SwiftUI

extension EnvironmentValues {
    /// Shared by a tab's cards and the product pages it pushes, so a page can grow out
    /// of the card that opened it. nil outside a tab (previews, sheets).
    @Entry var zoomNamespace: Namespace.ID?
}

extension View {
    /// Marks a card's photo as where the product page zooms from.
    @ViewBuilder
    func zoomSource(_ id: String, in namespace: Namespace.ID?) -> some View {
        if let namespace {
            matchedTransitionSource(id: id, in: namespace) { $0.clipShape(.rect(cornerRadius: Radius.lg, style: .continuous)) }
        } else {
            self
        }
    }

    /// Zooms this page from the card `id`, or slides in as usual when it wasn't opened
    /// from a card, or with Reduce Motion on.
    func zoomDestination(from id: String?, in namespace: Namespace.ID?) -> some View {
        modifier(ZoomDestination(id: id, namespace: namespace))
    }
}

private struct ZoomDestination: ViewModifier {
    let id: String?
    let namespace: Namespace.ID?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if let id, let namespace, !reduceMotion {
            content.navigationTransition(.zoom(sourceID: id, in: namespace))
        } else {
            content
        }
    }
}
