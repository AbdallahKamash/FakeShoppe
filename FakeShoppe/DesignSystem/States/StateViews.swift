//
//  StateViews.swift
//  FakeShoppe
//

import SwiftUI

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
