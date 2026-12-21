//
//  StateViews.swift
//  FakeShoppe
//

import SwiftUI

/// Nothing to show yet: an icon, a title, a sentence and an optional action.
/// Wraps `ContentUnavailableView` so empty states look the same everywhere.
struct EmptyStateView: View {
    let title: String
    let systemImage: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        ContentUnavailableView {
            Label {
                Text(title).font(.section)
            } icon: {
                Image(systemName: systemImage).foregroundStyle(Color.brand)
            }
        } description: {
            Text(message)
                .foregroundStyle(Color.textSecondary)
        } actions: {
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.primary)
                    .frame(maxWidth: 320)
            }
        }
        .frame(maxHeight: .infinity)
    }
}

/// Something failed to load: what happened and a Retry button.
struct ErrorStateView: View {
    var title = "Couldn't load this"
    let message: String
    let retry: () async -> Void

    @State private var isRetrying = false

    var body: some View {
        ContentUnavailableView {
            Label {
                Text(title).font(.section)
            } icon: {
                Image(systemName: "wifi.exclamationmark").foregroundStyle(Color.danger)
            }
        } description: {
            Text(message)
                .foregroundStyle(Color.textSecondary)
        } actions: {
            Button("Try Again") {
                Task {
                    isRetrying = true
                    await retry()
                    isRetrying = false
                }
            }
            .buttonStyle(.secondary)
            .isLoading(isRetrying)
            .frame(maxWidth: 320)
        }
        .frame(maxHeight: .infinity)
    }
}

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

#Preview("States") {
    TabView {
        Tab("Empty", systemImage: "tray") {
            EmptyStateView(title: "Your Bag is empty", systemImage: "bag",
                           message: "Items you add to your Bag will show up here.",
                           actionTitle: "Start Shopping") {}
        }
        Tab("Error", systemImage: "wifi.exclamationmark") {
            ErrorStateView(message: "Check your connection and try again.") {
                try? await Task.sleep(for: .seconds(1))
            }
        }
        Tab("Loading", systemImage: "hourglass") {
            ScrollView { LoadingStateView(shape: .grid) }
        }
    }
}
