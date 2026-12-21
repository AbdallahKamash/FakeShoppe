//
//  SettingsView.swift
//  FakeShoppe
//

import SwiftUI
import os

/// Account settings, shown as a sheet from the Profile tab.
struct SettingsView: View {
    @Environment(\.toast) private var toast
    @Environment(ProfileStore.self) private var profileStore
    @Environment(AuthCoordinator.self) private var auth
    @Environment(Router.self) private var router
    @Environment(ShopStore.self) private var shop
    @Environment(\.dismiss) private var dismiss

    @State private var confirmSignOut = false
    @State private var confirmDelete = false
    @State private var confirmClearHistory = false
    @State private var isWorking = false
    @State private var errorMessage: String?

    private var profile: Profile { profileStore.profile }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        avatar
                        VStack(alignment: .leading, spacing: 2) {
                            Text(profile.name.isEmpty ? "Your account" : profile.name)
                                .font(.headline)
                            if !profile.email.isEmpty {
                                Text(profile.email)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    .accessibilityElement(children: .combine)

                    LabeledContent("Email verified") {
                        Label(profile.verified ? "Yes" : "No",
                              systemImage: profile.verified ? "checkmark.seal.fill" : "exclamationmark.circle")
                            .foregroundStyle(profile.verified ? Color.success : Color.secondary)
                    }
                }

                Section {
                    LabeledContent("Items in cart", value: "\(shop.cartCount)")
                    LabeledContent("Saved items", value: "\(shop.wishlist.count)")
                    Button("Clear Recently Viewed") { confirmClearHistory = true }
                        .disabled(shop.recentlyViewed.isEmpty)
                } header: {
                    Text("Shopping")
                } footer: {
                    Text("Your cart, saved items and history are kept on this device.")
                }

                Section("About") {
                    LabeledContent("Version", value: appVersion)
                }

                Section {
                    Button("Sign Out") { confirmSignOut = true }
                        .disabled(isWorking)
                }

                Section {
                    Button("Delete Account", role: .destructive) { confirmDelete = true }
                        .disabled(isWorking)
                } footer: {
                    Text("Deleting your account permanently removes your profile. This can't be undone.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .overlay {
                if isWorking {
                    ProgressView()
                        .controlSize(.large)
                        .padding(24)
                        .background(.regularMaterial, in: RoundedRectangle(Radius.lg))
                }
            }
            .confirmationDialog("Sign out of FakeShoppe?", isPresented: $confirmSignOut, titleVisibility: .visible) {
                Button("Sign Out", role: .destructive) { signOut() }
            } message: {
                Text("Your cart and saved items on this device will be cleared.")
            }
            .confirmationDialog("Delete your account?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete Account", role: .destructive) { deleteAccount() }
            } message: {
                Text("Your profile will be permanently deleted. This can't be undone.")
            }
            .confirmationDialog("Clear recently viewed items?", isPresented: $confirmClearHistory, titleVisibility: .visible) {
                Button("Clear", role: .destructive) { shop.clearRecentlyViewed() }
            }
            .alert("Couldn't Delete Account", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage ?? "")
            }
        }
        .interactiveDismissDisabled(isWorking)
    }

    @ViewBuilder
    private var avatar: some View {
        Group {
            if let image = profileStore.image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Image("artist21").resizable().scaledToFill()
            }
        }
        .frame(width: 56, height: 56)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }

    private func signOut() {
        isWorking = true
        Task {
            await auth.signOut()
            leave()
        }
    }

    private func deleteAccount() {
        isWorking = true
        Task {
            do {
                try await auth.deleteAccount()
                leave()
                toast("Your account was deleted.", type: .success)
            } catch {
                isWorking = false
                Logger.auth.error("Deleting the account failed: \(String(describing: error), privacy: .public)")
                errorMessage = "Something went wrong. Check your connection and try again."
            }
        }
    }

    /// Clears local data and returns to the start screen.
    private func leave() {
        profileStore.clear()
        shop.reset()
        isWorking = false
        dismiss()
        router.replaceWith(.start)
    }
}

#Preview {
    SettingsView().previewEnvironment()
}
