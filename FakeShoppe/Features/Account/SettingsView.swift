//
//  SettingsView.swift
//  FakeShoppe
//

import SwiftUI
import os

/// Privacy & Data: what the app remembers, a copy of it, and deleting the account.
struct SettingsView: View {
    @Environment(ShopStore.self) private var shop
    @Environment(ShopServices.self) private var services
    @Environment(ProfileStore.self) private var profiles
    @State private var confirmClearHistory = false
    @State private var isDeleting = false
    @State private var export: ViewState<URL> = .idle
    @AppStorage(EventLog.isOnKey) private var sharesUsage = true

    var body: some View {
        Form {
            Group {
                Section {
                    Button("Clear Viewed Items and Searches") { confirmClearHistory = true }
                        .disabled(shop.recentlyViewed.isEmpty && shop.recentSearches.isEmpty)
                        .confirmationDialog("Clear viewed items and searches?", isPresented: $confirmClearHistory, titleVisibility: .visible) {
                            Button("Clear", role: .destructive) {
                                shop.clearRecentlyViewed()
                                shop.clearRecentSearches()
                            }
                        }
                } header: {
                    ListNote("On this device")
                } footer: {
                    ListNote("The lists of what you viewed and searched for stay on this device. A search itself is sent to the shop to find products.")
                }

                Section {
                    Toggle("Share Anonymous Counts", isOn: $sharesUsage)
                } footer: {
                    ListNote("Counts how many visits reach a product, the bag, checkout and an order. Never who, or which product.")
                }

                Section {
                    if let url = export.value {
                        ShareLink("Save or Share Your Data", item: url)
                    } else {
                        Button { prepareExport() } label: {
                            HStack {
                                Text("Download My Data")
                                if export.isLoading {
                                    Spacer()
                                    ProgressView()
                                }
                            }
                        }
                        .disabled(export.isLoading)
                    }
                } footer: {
                    Text(export.errorMessage ?? String(localized: "A JSON file with your profile, orders, addresses, reviews, bag and wishlist."))
                        .foregroundStyle(export.errorMessage == nil ? Color.textSecondary : Color.danger)
                        .onChange(of: export.isLoading) { _, isLoading in
                            guard !isLoading else { return }
                            AccessibilityNotification.Announcement(export.errorMessage ?? String(localized: "Your data is ready to save or share.")).post()
                        }
                }

                Section {
                    Button("Delete Account", role: .destructive) { isDeleting = true }.foregroundStyle(Color.danger)
                } footer: {
                    ListNote("Removes your account and personal data for good.")
                }
            }
            .listRowBackground(Color.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Color.ground)
        .navigationTitle("Privacy & Data")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isDeleting) { DeleteAccountSheet() }
        .onDisappear {
            // The file holds personal data, so it isn't left behind.
            if let url = export.value { try? FileManager.default.removeItem(at: url) }
            export = .idle
        }
    }

    private func prepareExport() {
        export = .loading
        Task {
            do {
                export = .loaded(try await AccountExport.make(profile: profiles.profile, shop: shop, services: services).write())
            } catch {
                Logger.profile.error("Preparing the data export failed: \(String(describing: error), privacy: .public)")
                export = .failed(String(localized: "We couldn't gather all of your data. Check your connection and try again."))
            }
        }
    }
}

#Preview {
    NavigationStack { SettingsView() }.previewEnvironment()
}
