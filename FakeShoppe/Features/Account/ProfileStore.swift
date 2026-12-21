//
//  ProfileStore.swift
//  FakeShoppe
//

import SwiftUI
import os

/// The signed-in user's profile: the value screens show, its copy saved on the
/// device, the photo, and loading and saving them through `ProfileService` and
/// `AvatarService`.
@MainActor
@Observable
final class ProfileStore {
    var profile: Profile = .empty {
        didSet { persist() }
    }
    /// The photo, decoded once. Shown from the device's copy while the newest one loads.
    private(set) var image: UIImage?

    private let service: any ProfileService
    private let avatars: any AvatarService
    private let directory: URL
    private let storedFile: CodableFile<Profile>
    private let lastAccountFile: CodableFile<LastAccount>

    /// Who last signed in on this device. Kept after signing out, so Sign in can say
    /// "Welcome back, Ada"; cleared by "Not you?" and by deleting the account.
    nonisolated struct LastAccount: Codable, Equatable, Sendable {
        let id: String
        let name: String
        let email: String

        var firstName: String {
            name.split(separator: " ").first.map(String.init) ?? name
        }
    }

    private(set) var lastAccount: LastAccount?

    /// - Parameters:
    ///   - directory: where the saved profile, the photo cache and the pending photo
    ///     live; tests pass a temporary folder.
    ///   - legacyDefaults: where older versions kept them, moved into files once;
    ///     nil skips the move.
    init(service: any ProfileService,
         avatars: any AvatarService,
         directory: URL = CodableFile<Profile>.defaultDirectory,
         legacyDefaults: UserDefaults? = .standard) {
        self.service = service
        self.avatars = avatars
        self.directory = directory
        storedFile = CodableFile("profile", in: directory)
        lastAccountFile = CodableFile("last-account", in: directory)
        if let legacyDefaults {
            migrateFromDefaults(legacyDefaults)
        }
        lastAccount = lastAccountFile.load() ?? storedFile.load().flatMap {
            $0.id.isEmpty ? nil : LastAccount(id: $0.id, name: $0.name, email: $0.email)
        }
    }

    // MARK: Loading and saving

    /// Loads `user`'s profile and its photo, and uploads a photo chosen at sign-up.
    /// The server creates the row when the account is made; if it's somehow missing,
    /// the profile is built from the account so the app still works, and the next
    /// load picks the row up.
    func load(for user: AuthUser) async throws {
        let userId = user.id
        guard let row = try await service.fetchProfile(id: userId) else {
            Logger.profile.error("No profile row for the signed-in user; using the account's details")
            let name = user.name ?? (profile.id == userId ? profile.name : "")
            profile = Profile(id: userId, name: name, email: user.email ?? "", avatarPath: nil,
                              firstTime: true, verified: user.isEmailConfirmed)
            image = pendingPhoto(for: userId).flatMap(UIImage.init(data:))
            return
        }
        profile = Profile(row)

        if let pending = pendingPhoto(for: userId) {
            try await setPhoto(pending)
            setPendingPhoto(nil, for: userId)
            return
        }
        if row.avatarPath == nil, let legacy = row.image {
            // Shows the photo either way; if the move failed it is tried again next load.
            await moveLegacyPhoto(legacy)
            return
        }
        await loadPhoto(for: row)
    }

    /// Fetches the profile again, and the photo if it changed. Failures are logged;
    /// the screen keeps what it has.
    func refresh() async {
        let id = profile.id
        guard !id.isEmpty else { return }
        do {
            if let row = try await service.fetchProfile(id: id), profile.id == id {
                profile = Profile(row)
                await loadPhoto(for: row)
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

    /// Uploads `jpeg` as the photo, points the profile at it and shows it.
    func setPhoto(_ jpeg: Data) async throws {
        let id = profile.id
        let path = try await avatars.upload(jpeg, forUser: id)
        try await update(ProfileChanges(avatarPath: path, clearsLegacyImage: true))
        guard profile.id == id else { return }
        image = UIImage(data: jpeg)
        // Saved without a version: the next load sees the new updated_at and
        // downloads once, which also confirms the upload.
        photoCacheFile(for: id).save(CachedPhoto(version: nil, jpeg: jpeg))
    }

    /// Removes the photo from Storage, then from the profile and the device.
    func removePhoto() async throws {
        let id = profile.id
        guard !id.isEmpty else { return }
        try await avatars.removePhoto(forUser: id)
        try await update(ProfileChanges(clearsAvatar: true))
        photoCacheFile(for: id).remove()
        image = nil
    }

    func clear() {
        profile = .empty
        image = nil
    }

    /// Deletes the photo from Storage and the device, before the account itself is
    /// deleted (the database can't delete Storage files).
    func deletePhoto() async throws {
        let id = profile.id
        guard !id.isEmpty else { return }
        try await avatars.removePhoto(forUser: id)
        photoCacheFile(for: id).remove()
        image = nil
    }

    // MARK: Photo

    /// The photo saved on the device, with the `updated_at` of the row it came from.
    private struct CachedPhoto: Codable {
        let version: String?
        let jpeg: Data
    }

    private func photoCacheFile(for userId: String) -> CodableFile<CachedPhoto> {
        CodableFile("photo-\(userId.lowercased())", in: directory)
    }

    /// Shows the cached photo at once, then downloads it if the row changed since.
    private func loadPhoto(for row: ProfileRow) async {
        let cache = photoCacheFile(for: row.id)
        guard let path = row.avatarPath else {
            image = nil
            cache.remove()
            return
        }
        let cached = cache.load()
        if let cached, image == nil {
            image = UIImage(data: cached.jpeg)
        }
        if let cached, cached.version != nil, cached.version == row.updatedAt { return }
        do {
            let jpeg = try await avatars.download(path: path)
            guard profile.id == row.id else { return }
            image = UIImage(data: jpeg)
            cache.save(CachedPhoto(version: row.updatedAt, jpeg: jpeg))
        } catch {
            Logger.profile.error("Downloading the photo failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// Moves a photo kept as base64 in the row (before Storage) into the bucket,
    /// resized like a new one. If anything fails the row is left as it was, the
    /// photo is still shown, and the move is tried again on the next load.
    private func moveLegacyPhoto(_ base64: String) async {
        guard let decoded = Data(base64Encoded: base64).flatMap(UIImage.init(data:)) else { return }
        image = decoded
        guard let jpeg = AvatarImage.jpegData(from: decoded) else { return }
        do {
            try await setPhoto(jpeg)
        } catch {
            Logger.profile.error("Moving the photo to Storage failed: \(String(describing: error), privacy: .public)")
        }
    }

    // MARK: Photo chosen at sign-up

    /// A photo picked on Create Account is uploaded once the user has a session,
    /// which may be after they confirm their email, possibly on a later launch.
    /// Kept in a file until then. Older versions saved it as a base64 string,
    /// which `Data` decodes from as it is.
    private func pendingPhotoFile(for userId: String) -> CodableFile<Data> {
        CodableFile("pending-photo-\(userId.lowercased())", in: directory)
    }

    func setPendingPhoto(_ jpeg: Data?, for userId: String) {
        let file = pendingPhotoFile(for: userId)
        if let jpeg { file.save(jpeg) } else { file.remove() }
    }

    func pendingPhoto(for userId: String) -> Data? {
        pendingPhotoFile(for: userId).load()
    }

    /// Shows a photo that isn't uploaded yet (the one picked at sign-up).
    func showPhoto(_ jpeg: Data?) {
        image = jpeg.flatMap(UIImage.init(data:))
    }

    // MARK: Saved on the device

    /// The profile saved by the last session. Its photo is cached separately.
    var storedProfile: Profile? { storedFile.load() }

    /// Shows the saved profile, e.g. when a stored session is restored at launch.
    /// Skipped if it belongs to a different user than `sessionUser`.
    func restoreStored(for sessionUser: AuthUser?) {
        guard let storedProfile else { return }
        if let sessionUser, storedProfile.id.lowercased() != sessionUser.id.lowercased() {
            return
        }
        profile = storedProfile
        image = photoCacheFile(for: storedProfile.id).load().flatMap { UIImage(data: $0.jpeg) }
    }

    /// Saves the profile whenever it changes, and removes it when cleared.
    private func persist() {
        if profile.id.isEmpty {
            storedFile.remove()
        } else {
            storedFile.save(profile)
            let account = LastAccount(id: profile.id, name: profile.name, email: profile.email)
            if account != lastAccount {
                lastAccount = account
                lastAccountFile.save(account)
            }
        }
    }

    /// The last account's photo, if it is still cached on the device.
    var lastAccountPhoto: UIImage? {
        lastAccount.flatMap { photoCacheFile(for: $0.id).load() }.flatMap { UIImage(data: $0.jpeg) }
    }

    /// "Not you?": forgets who last signed in here, and their cached photo.
    func forgetLastAccount() {
        if let lastAccount, lastAccount.id != profile.id {
            photoCacheFile(for: lastAccount.id).remove()
        }
        lastAccount = nil
        lastAccountFile.remove()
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
                avatarPath: nil,
                firstTime: defaults.object(forKey: "storedProfileFirstTime") as? Bool ?? true,
                verified: defaults.bool(forKey: "storedProfileVerified")
            ))
        }
        legacyKeys.forEach(defaults.removeObject(forKey:))

        let prefix = "pendingProfileImage."
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix) {
            if let base64 = defaults.string(forKey: key), let jpeg = Data(base64Encoded: base64) {
                setPendingPhoto(jpeg, for: String(key.dropFirst(prefix.count)))
            }
            defaults.removeObject(forKey: key)
        }
    }
}
