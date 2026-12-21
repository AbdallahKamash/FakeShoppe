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
    private let directory: URL
    private let storedFile: CodableFile<Profile>

    /// - Parameters:
    ///   - directory: where the saved profile and pending photo live; tests pass a temporary folder.
    ///   - legacyDefaults: where older versions kept them, moved into files once;
    ///     nil skips the move.
    init(service: any ProfileService,
         directory: URL = CodableFile<Profile>.defaultDirectory,
         legacyDefaults: UserDefaults? = .standard) {
        self.service = service
        self.directory = directory
        storedFile = CodableFile("profile", in: directory)
        if let legacyDefaults {
            migrateFromDefaults(legacyDefaults)
        }
    }

    // MARK: Loading and saving

    /// Loads `user`'s profile and uploads a photo chosen at sign-up. The server creates
    /// the row when the account is made; if it's somehow missing, the profile is built
    /// from the account so the app still works, and the next load picks the row up.
    func load(for user: AuthUser) async throws {
        let userId = user.id
        let pendingImage = pendingImage(for: userId)

        if let row = try await service.fetchProfile(id: userId) {
            profile = Profile(row)
            if let pendingImage {
                try await update(ProfileChanges(image: pendingImage))
            }
            setPendingImage(nil, for: userId)
        } else {
            Logger.profile.error("No profile row for the signed-in user; using the account's details")
            let name = user.name ?? (profile.id == userId ? profile.name : "")
            profile = Profile(id: userId, name: name, email: user.email ?? "", image: pendingImage,
                              firstTime: true, verified: user.isEmailConfirmed)
        }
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
    /// Kept in a file until then; Phase 4 replaces this with an upload to Storage.
    private func pendingImageFile(for userId: String) -> CodableFile<String> {
        CodableFile("pending-photo-\(userId.lowercased())", in: directory)
    }

    func setPendingImage(_ image: String?, for userId: String) {
        let file = pendingImageFile(for: userId)
        if let image { file.save(image) } else { file.remove() }
    }

    func pendingImage(for userId: String) -> String? {
        pendingImageFile(for: userId).load()
    }

    // MARK: Saved on the device

    /// The profile saved by the last session, without the photo (photos are large
    /// and are fetched again when shown).
    var storedProfile: Profile? { storedFile.load() }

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
        if profile.id.isEmpty {
            storedFile.remove()
        } else {
            storedFile.save(profile.withoutImage)
        }
    }

    /// Moves what older versions kept in UserDefaults into files, then deletes the keys:
    /// the saved profile (as one value, or one key per field before that) and pending photos.
    private func migrateFromDefaults(_ defaults: UserDefaults) {
        storedFile.migrate(fromDefaultsKey: "storedProfile", in: defaults)

        let legacyKeys = ["storedProfileId", "storedProfileName", "storedProfileEmail",
                          "storedProfileImage", "storedProfileFirstTime", "storedProfileVerified"]
        if !storedFile.exists, let id = defaults.string(forKey: "storedProfileId"), !id.isEmpty {
            storedFile.save(Profile(
                id: id,
                name: defaults.string(forKey: "storedProfileName") ?? "",
                email: defaults.string(forKey: "storedProfileEmail") ?? "",
                image: nil,
                firstTime: defaults.object(forKey: "storedProfileFirstTime") as? Bool ?? true,
                verified: defaults.bool(forKey: "storedProfileVerified")
            ))
        }
        legacyKeys.forEach(defaults.removeObject(forKey:))

        let prefix = "pendingProfileImage."
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix) {
            if let image = defaults.string(forKey: key) {
                setPendingImage(image, for: String(key.dropFirst(prefix.count)))
            }
            defaults.removeObject(forKey: key)
        }
    }
}
