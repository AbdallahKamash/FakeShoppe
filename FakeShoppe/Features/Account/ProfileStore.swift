//
//  ProfileStore.swift
//  FakeShoppe
//

import SwiftUI
import os

/// The signed-in user's profile: the value screens show, its copy saved on the
/// device, the decoded photo, and loading and saving it through `ProfileService`.
@MainActor
@Observable
final class ProfileStore {
    var profile: Profile = .empty {
        didSet {
            if profile.image != oldValue.image {
                image = base64StringToImage(profile.image)
            }
            persist()
        }
    }
    /// The decoded photo. Decoded once when the base64 string changes, so views
    /// don't decode a multi-MB string on every render.
    private(set) var image: UIImage?

    private let service: any ProfileService
    private let defaults: UserDefaults

    init(service: any ProfileService, defaults: UserDefaults = .standard) {
        self.service = service
        self.defaults = defaults
        Self.migrateLegacyStoredProfile(in: defaults)
    }

    // MARK: Loading and saving

    /// Loads `user`'s profile, creating the row if it doesn't exist yet (the first
    /// sign-in after sign-up), and uploads a photo chosen at sign-up.
    func load(for user: AuthUser) async throws {
        let userId = user.id
        let pendingImage = pendingImage(for: userId)

        if let row = try await service.fetchProfile(id: userId) {
            profile = Profile(row)
            if let pendingImage {
                try await update(ProfileChanges(image: pendingImage))
            }
        } else {
            let name = user.name ?? (profile.id == userId ? profile.name : "")
            let row = ProfileRow(id: userId, name: name, email: user.email ?? "", image: pendingImage,
                                 firstTime: true, verified: user.isEmailConfirmed)
            try await service.createProfile(row)
            profile = Profile(row)
        }
        setPendingImage(nil, for: userId)
    }

    /// Fetches the profile again (photo included). Failures are logged; the screen keeps what it has.
    func refresh() async {
        let id = profile.id
        guard !id.isEmpty else { return }
        do {
            if let row = try await service.fetchProfile(id: id), profile.id == id {
                profile = Profile(row)
            }
        } catch {
            Logger.profile.error("Refreshing the profile failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// Saves `changes` and applies them locally. Nothing is fetched back, so fields
    /// that weren't changed (like the photo) are left alone.
    /// - Throws: if the save fails, so callers don't assume it worked.
    func update(_ changes: ProfileChanges) async throws {
        let id = profile.id
        do {
            try await service.updateProfile(id: id, changes)
        } catch {
            Logger.profile.error("Profile update failed: \(error.localizedDescription, privacy: .public)")
            throw error
        }
        if profile.id == id {
            profile = profile.applying(changes)
        }
    }

    func clear() {
        profile = .empty
    }

    // MARK: Photo chosen at sign-up

    /// A photo picked on Create Account is uploaded once the user has a session,
    /// which may be after they confirm their email, possibly on a later launch.
    private static func pendingImageKey(_ userId: String) -> String { "pendingProfileImage.\(userId.lowercased())" }

    func setPendingImage(_ image: String?, for userId: String) {
        defaults.set(image, forKey: Self.pendingImageKey(userId))
    }

    func pendingImage(for userId: String) -> String? {
        defaults.string(forKey: Self.pendingImageKey(userId))
    }

    // MARK: Saved on the device

    private static let storedProfileKey = "storedProfile"

    /// The profile saved by the last session, without the photo (photos are large
    /// and are fetched again when shown).
    var storedProfile: Profile? {
        guard let data = defaults.data(forKey: Self.storedProfileKey) else { return nil }
        return try? JSONDecoder().decode(Profile.self, from: data)
    }

    /// Shows the saved profile, e.g. when a stored session is restored at launch.
    /// Skipped if it belongs to a different user than `sessionUser`.
    func restoreStored(for sessionUser: AuthUser?) {
        guard let storedProfile else { return }
        if let sessionUser, storedProfile.id.lowercased() != sessionUser.id.lowercased() {
            return
        }
        profile = storedProfile
    }

    /// Saves the profile whenever it changes, and removes it when cleared.
    private func persist() {
        guard !profile.id.isEmpty else {
            defaults.removeObject(forKey: Self.storedProfileKey)
            return
        }
        if let data = try? JSONEncoder().encode(profile.withoutImage) {
            defaults.set(data, forKey: Self.storedProfileKey)
        }
    }

    /// Moves a profile saved under the old one-key-per-field scheme to the single
    /// stored value, so existing installs keep their signed-in profile.
    private static func migrateLegacyStoredProfile(in defaults: UserDefaults) {
        let legacyKeys = ["storedProfileId", "storedProfileName", "storedProfileEmail",
                          "storedProfileImage", "storedProfileFirstTime", "storedProfileVerified"]
        guard defaults.object(forKey: "storedProfileId") != nil else { return }
        if defaults.data(forKey: storedProfileKey) == nil,
           let id = defaults.string(forKey: "storedProfileId"), !id.isEmpty {
            let legacy = Profile(
                id: id,
                name: defaults.string(forKey: "storedProfileName") ?? "",
                email: defaults.string(forKey: "storedProfileEmail") ?? "",
                image: nil,
                firstTime: defaults.object(forKey: "storedProfileFirstTime") as? Bool ?? true,
                verified: defaults.bool(forKey: "storedProfileVerified")
            )
            if let data = try? JSONEncoder().encode(legacy) {
                defaults.set(data, forKey: storedProfileKey)
            }
        }
        legacyKeys.forEach(defaults.removeObject(forKey:))
    }
}
