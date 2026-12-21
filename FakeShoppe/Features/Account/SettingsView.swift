//
//  SettingsView.swift
//  FakeShoppe
//

import SwiftUI
import os

/// Account settings, pushed on the Profile tab's stack (`TabRoute.settings`). The back
/// button and the edge swipe close it; there is no Done button.
struct SettingsView: View {
    @Environment(\.toast) private var toast
    @Environment(ProfileStore.self) private var profileStore
    @Environment(AuthCoordinator.self) private var auth
    @Environment(Router.self) private var router
    @Environment(ShopStore.self) private var shop

    @State private var confirmSignOut = false
    @State private var confirmDelete = false
    @State private var confirmClearHistory = false
    @State private var model = SettingsModel()
    /// The photo in the picker; changing it uploads or removes it.
    @State private var photo: UIImage?
    @State private var isSavingPhoto = false

    private var isWorking: Bool { model.state.isLoading }

    private var profile: Profile { profileStore.profile }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    ImagePickerWithCrop(finalImage: $photo, size: 56)
                        .overlay { if isSavingPhoto { ProgressView() } }
                        .disabled(isSavingPhoto)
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
                    .accessibilityElement(children: .combine)
                }
                .padding(.vertical, 4)

                LabeledContent("Email verified") {
                    Label(profile.verified ? "Yes" : "No",
                          systemImage: profile.verified ? "checkmark.seal.fill" : "exclamationmark.circle")
                        .foregroundStyle(profile.verified ? Color.success : Color.secondary)
                }
            }

            Section {
                LabeledContent("Items in bag", value: "\(shop.cartCount)")
                LabeledContent("Saved items", value: "\(shop.wishlist.count)")
                Button("Clear Recently Viewed") { confirmClearHistory = true }
                    .disabled(shop.recentlyViewed.isEmpty)
                    // Each confirmation sits on its own button, so on iPad the popover points at it.
                    .confirmationDialog("Clear recently viewed items?", isPresented: $confirmClearHistory,
                                        titleVisibility: .visible) {
                        Button("Clear", role: .destructive) { shop.clearRecentlyViewed() }
                    }
            } header: {
                Text("Shopping")
            } footer: {
                Text("Your bag and saved items are kept with your account.")
            }

            Section {
                LabeledContent("Version", value: appVersion)
                // A typed route, so the tab's path knows it is showing (pop to root, restore).
                NavigationLink("Photo Credits", value: TabRoute.photoCredits)
            } header: {
                Text("About")
            } footer: {
                Text("FakeShoppe is a demo shopping app by Abdallah Kamash. Nothing is really sold or shipped. Product photos are from Unsplash and don't show the real items.")
            }

            Section {
                Button("Sign Out") { confirmSignOut = true }
                    .disabled(isWorking)
                    .confirmationDialog("Sign out of FakeShoppe?", isPresented: $confirmSignOut,
                                        titleVisibility: .visible) {
                        Button("Sign Out", role: .destructive) { signOut() }
                    } message: {
                        Text("Your bag and wishlist are saved to your account and come back when you sign in.")
                    }
            }

            Section {
                Button("Delete Account", role: .destructive) { confirmDelete = true }
                    .disabled(isWorking)
                    .confirmationDialog("Delete your account?", isPresented: $confirmDelete,
                                        titleVisibility: .visible) {
                        Button("Delete Account", role: .destructive) { deleteAccount() }
                    } message: {
                        Text("Your profile will be permanently deleted. This can't be undone.")
                    }
            } footer: {
                Text("Deleting your account permanently removes your profile. This can't be undone.")
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { photo = profileStore.image }
        .onChange(of: photo) { _, newPhoto in savePhoto(newPhoto) }
        .overlay {
            if isWorking {
                ProgressView()
                    .controlSize(.large)
                    .padding(24)
                    .background(.regularMaterial, in: RoundedRectangle(Radius.lg))
            }
        }
        .alert("Couldn't Delete Account", isPresented: $model.isShowingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(model.state.errorMessage ?? "")
        }
    }

    /// Uploads a new photo or removes it, then shows what the server has.
    private func savePhoto(_ newPhoto: UIImage?) {
        guard newPhoto !== profileStore.image else { return }
        isSavingPhoto = true
        Task {
            defer {
                isSavingPhoto = false
                photo = profileStore.image
            }
            do {
                if let jpeg = AvatarImage.jpegData(from: newPhoto) {
                    try await profileStore.setPhoto(jpeg)
                } else {
                    try await profileStore.removePhoto()
                }
            } catch {
                toast(AppError(error, log: .profile).message, type: .error)
            }
        }
    }

    private func signOut() {
        Task {
            await model.signOut(auth: auth, shop: shop)
            leave()
        }
    }

    private func deleteAccount() {
        Task {
            if await model.deleteAccount(auth: auth, shop: shop) {
                leave()
                toast("Your account was deleted.", type: .success)
            }
        }
    }

    /// Returns to the start screen. Replacing the root clears every tab's history,
    /// Settings included, so there is nothing to dismiss first.
    private func leave() {
        router.replaceWith(.start)
    }
}

#Preview {
    NavigationStack { SettingsView() }.previewEnvironment()
}
