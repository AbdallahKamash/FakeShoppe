//
//  LoadingStateView.swift
//  FakeShoppe
//

import SwiftUI

/// Placeholder blocks shaped like the content that's coming. They shimmer
/// gently, and stay still when Reduce Motion is on. Hidden from VoiceOver,
/// which hears "Loading" instead.
struct LoadingStateView: View {
    enum Shape { case rail, grid, list }

    var shape: Shape = .rail

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isBright = false

    var body: some View {
        Group {
            switch shape {
            case .rail:
                // A rail runs off the edge like the real one, without widening its parent.
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: Spacing.md) {
                        ForEach(0..<3, id: \.self) { _ in card.frame(width: 150) }
                    }
                    .padding(.horizontal, Spacing.lg)
                }
                .scrollDisabled(true)
                .scrollIndicators(.hidden)
            case .grid:
                LazyVGrid(columns: [GridItem(.flexible(), spacing: Spacing.md), GridItem(.flexible())], spacing: Spacing.lg) {
                    ForEach(0..<4, id: \.self) { _ in card }
                }
                .padding(.horizontal, Spacing.lg)
            case .list:
                VStack(spacing: Spacing.md) {
                    ForEach(0..<5, id: \.self) { _ in row }
                }
                .padding(.horizontal, Spacing.lg)
            }
        }
        .opacity(isBright ? 1 : 0.55)
        .onAppear {
            guard !reduceMotion else { isBright = true; return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                isBright = true
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loading")
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            RoundedRectangle(Radius.lg).fill(Color.surfaceSunken).aspectRatio(4 / 5, contentMode: .fit)
            RoundedRectangle(Radius.sm).fill(Color.surfaceSunken).frame(height: 14)
            RoundedRectangle(Radius.sm).fill(Color.surfaceSunken).frame(width: 60, height: 14)
        }
    }

    private var row: some View {
        HStack(spacing: Spacing.md) {
            RoundedRectangle(Radius.md).fill(Color.surfaceSunken).frame(width: 56, height: 70)
            VStack(alignment: .leading, spacing: Spacing.sm) {
                RoundedRectangle(Radius.sm).fill(Color.surfaceSunken).frame(height: 14)
                RoundedRectangle(Radius.sm).fill(Color.surfaceSunken).frame(width: 100, height: 12)
            }
        }
    }
}
