//
//  EditProfileView.swift
//  FakeShoppe
//

import SwiftUI

struct EditProfileView: View {
    @Environment(ProfileStore.self) private var profiles
    @Environment(SessionStore.self) private var session
    @Environment(\.toast) private var toast
    @State private var model = EditProfileModel()
    /// The photo in the picker; changing it uploads or removes it.
    @State private var photo: UIImage?
    @State private var isSavingPhoto = false
    @FocusState private var focus: EditProfileModel.Field?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xxl) {
                ImagePickerWithCrop(finalImage: $photo, size: 96)
                    .overlay { if isSavingPhoto { ProgressView() } }
                    .disabled(isSavingPhoto)
                    .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: Spacing.md) {
                    FormField(label: String(localized: "Name"), text: $model.name, kind: .name, error: $model.nameError, focus: $focus, field: .name)
                    Button("Save Name") {
                        focus = nil
                        Task { if await model.saveName(in: profiles) { toast(String(localized: "Name saved."), type: .success) } }
                    }
                    .buttonStyle(.secondary)
                    .isLoading(model.saving == .name)
                    .disabled(model.name == profiles.profile.name)
                }

                VStack(alignment: .leading, spacing: Spacing.md) {
                    FormField(label: String(localized: "Email"), text: $model.email, kind: .email,
                              helper: String(localized: "We'll send a link to the new address. Your email changes when you open it."),
                              error: $model.emailError, focus: $focus, field: .email)
                    Button("Change Email") {
                        focus = nil
                        Task {
                            if await model.saveEmail(session: session, current: profiles.profile.email) {
                                toast(String(localized: "Check \(model.email) for a link to confirm the change."), type: .success)
                            }
                        }
                    }
                    .buttonStyle(.secondary)
                    .isLoading(model.saving == .email)
                    .disabled(model.email == profiles.profile.email)
                }

                VStack(alignment: .leading, spacing: Spacing.md) {
                    FormField(label: String(localized: "Current password"), text: $model.currentPassword, kind: .password(validatesStrength: false),
                              error: $model.currentPasswordError, focus: $focus, field: .currentPassword)
                    FormField(label: String(localized: "New password"), text: $model.newPassword, kind: .password(validatesStrength: true),
                              error: $model.newPasswordError, focus: $focus, field: .newPassword)
                    Button("Change Password") {
                        focus = nil
                        Task {
                            if await model.savePassword(session: session) {
                                toast(String(localized: "Password changed."), type: .success)
                            } else {
                                focus = model.currentPasswordError.isEmpty ? .newPassword : .currentPassword
                            }
                        }
                    }
                    .buttonStyle(.secondary)
                    .isLoading(model.saving == .newPassword)
                    .disabled(model.currentPassword.isEmpty || model.newPassword.isEmpty)
                }
            }
            .padding(Spacing.lg)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.ground)
        .navigationTitle("Edit Profile")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            photo = profiles.image
            model.start(with: profiles.profile)
        }
        .onChange(of: photo) { _, newPhoto in savePhoto(newPhoto) }
    }

    /// Uploads a new photo or removes it, then shows what the server has.
    private func savePhoto(_ newPhoto: UIImage?) {
        guard newPhoto !== profiles.image else { return }
        isSavingPhoto = true
        Task {
            defer {
                isSavingPhoto = false
                photo = profiles.image
            }
            do {
                if let jpeg = AvatarImage.jpegData(from: newPhoto) {
                    try await profiles.setPhoto(jpeg)
                    toast(String(localized: "Photo saved."), type: .success)
                } else {
                    try await profiles.removePhoto()
                    toast(String(localized: "Photo removed."), type: .success)
                }
            } catch {
                toast(AppError(error, log: .profile).message, type: .error)
            }
        }
    }
}

#Preview {
    NavigationStack { EditProfileView() }.previewEnvironment()
}
