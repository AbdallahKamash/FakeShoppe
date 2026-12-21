//
//  OfflineBanner.swift
//  FakeShoppe
//

import SwiftUI

/// A slim strip that says the app is offline. It blocks nothing: shopping goes on.
///
/// The wording is true because the catalog is `catalog.json`, bundled with the app,
/// the bag and wishlist are kept in files on the device, and product photos come
/// from `ImagePipeline`'s disk cache (photos never opened before stay as placeholders).
struct OfflineBanner: View {
    static let message = String(localized: "You're offline: showing saved items")

    var body: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: "wifi.slash")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.warning)
                .accessibilityHidden(true)
            Text(Self.message)
                .font(.footnote.weight(.medium))
                .foregroundStyle(Color.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, Spacing.lg)
        .padding(.vertical, Spacing.sm)
        .frame(maxWidth: .infinity)
        .background(Color.surfaceSunken)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.hairline).frame(height: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("offlineBanner")
        // VoiceOver users can't see it slide in, so say it once when it appears.
        .onAppear { AccessibilityNotification.Announcement(Self.message).post() }
    }
}

extension View {
    /// Shows `OfflineBanner` above the content while `isOffline`, pushing the content
    /// (navigation bars included) down rather than covering a title or the tab bar.
    func offlineBanner(isOffline: Bool) -> some View {
        modifier(OfflineBannerModifier(isOffline: isOffline))
    }
}

private struct OfflineBannerModifier: ViewModifier {
    let isOffline: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        // Stacked above the content rather than a safe-area inset: an inset left the
        // navigation bar's buttons under the banner, while stacking gives the tabs a
        // shorter frame, so their bars lay out below it.
        VStack(spacing: 0) {
            if isOffline {
                OfflineBanner()
                    .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
            }
            content
        }
        .animation(.standard, value: isOffline)
    }
}

#Preview {
    NavigationStack {
        List(1..<20) { Text("Row \($0)") }
            .navigationTitle("Shop")
    }
    .offlineBanner(isOffline: true)
}
