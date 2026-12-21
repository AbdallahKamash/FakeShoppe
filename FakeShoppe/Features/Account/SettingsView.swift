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
        NavigationStack {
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
                    LabeledContent("Items in cart", value: "\(shop.cartCount)")
                    LabeledContent("Saved items", value: "\(shop.wishlist.count)")
                    Button("Clear Recently Viewed") { confirmClearHistory = true }
                        .disabled(shop.recentlyViewed.isEmpty)
                } header: {
                    Text("Shopping")
                } footer: {
                    Text("Your cart, saved items and history are kept on this device.")
                }

                Section {
                    LabeledContent("Version", value: appVersion)
                    NavigationLink("Photo Credits") { PhotoCreditsView() }
                } header: {
                    Text("About")
                } footer: {
                    Text("FakeShoppe is a demo shopping app by Abdallah Kamash. Nothing is really sold or shipped. Product photos are from Unsplash and don't show the real items.")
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
            .onAppear { photo = profileStore.image }
            .onChange(of: photo) { _, newPhoto in savePhoto(newPhoto) }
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
            .alert("Couldn't Delete Account", isPresented: $model.isShowingError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(model.state.errorMessage ?? "")
            }
        }
        .interactiveDismissDisabled(isWorking)
    }

    @ViewBuilder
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

    /// Closes Settings and returns to the start screen.
    private func leave() {
        dismiss()
        router.replaceWith(.start)
    }
}

#Preview {
    SettingsView().previewEnvironment()
}
