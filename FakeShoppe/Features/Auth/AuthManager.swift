//
//  AuthManager.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import SwiftUI
import os

/// The session and the signed-in user's profile. Talks to the backend only
/// through `AuthService` and `ProfileService`, so it runs on fakes in previews and tests.
@MainActor
@Observable
final class AuthManager {

    var authState: AuthState = .loading
    /// Set when a password-recovery link has signed the user in; the root view
    /// routes to Reset Password and clears it.
    var pendingPasswordRecovery = false
    var currentProfile: Profile = .empty {
        didSet {
            if currentProfile.image != oldValue.image {
                profileImage = base64StringToImage(currentProfile.image)
            }
            persistProfile()
        }
    }
    /// The decoded profile photo. Decoded once when the base64 string changes,
    /// so views don't decode a multi-MB string on every render.
    private(set) var profileImage: UIImage?

    private let auth: any AuthService
    private let profiles: any ProfileService
    /// Loads the stored session, then starts the auth listener. Awaited by tests.
    private(set) var startup: Task<Void, Never>?
    /// Keeps the auth listener alive for the lifetime of the manager.
    private var authChangesTask: Task<Void, Never>?

    init(auth: any AuthService, profiles: any ProfileService) {
        self.auth = auth
        self.profiles = profiles
        Self.migrateLegacyStoredProfile()
        startup = Task { [weak self] in
            await self?.refreshSession()
            self?.observeAuthChanges()
        }
    }

    private func observeAuthChanges() {
        authChangesTask?.cancel()
        let events = auth.events()
        authChangesTask = Task { [weak self] in
            for await event in events {
                guard let self, !Task.isCancelled else { return }
                if event.isPasswordRecovery {
                    self.pendingPasswordRecovery = true
                }
                self.authState = event.user.map(AuthState.authenticated) ?? .unauthenticated
            }
        }
    }

    /// The user of the current session, without a network call.
    var currentUser: AuthUser? {
        if case .authenticated(let user) = authState { return user }
        return auth.currentUser
    }

    /// Creates the account. The profile row is written once there is a session
    /// (see `loadProfile`), because the `profiles` rules only let users write their own row.
    ///
    /// - Returns: `true` if the user is signed in now; `false` if they must confirm their email first.
    /// - Throws: `AuthFailure.emailInUse` if the email already has an account.
    @discardableResult
    func signUp(email: String, password: String, name: String, image: String? = nil) async throws -> Bool {
        let result = try await auth.signUp(email: email, password: password, name: name)
        let userId = result.user.id
        setPendingImage(image, for: userId)
        // Kept on the device so Verify Email can show the address and photo before sign-in.
        currentProfile = Profile(id: userId, name: name, email: email, image: image, firstTime: true, verified: false)

        guard result.isSignedIn else { return false }
        authState = .authenticated(result.user)
        try await loadProfile(for: result.user)
        return true
    }

    /// Signs in, then loads (or first creates) the user's profile.
    /// - Throws: an `AuthFailure`.
    func signIn(email: String, password: String) async throws {
        let user = try await auth.signIn(email: email, password: password)
        authState = .authenticated(user)
        try await loadProfile(for: user)
    }

    /// Loads the signed-in user's profile into `currentProfile`, creating the row if it
    /// doesn't exist yet (the first sign-in after sign-up), and uploads a photo chosen at sign-up.
    func loadProfile(for user: AuthUser) async throws {
        let userId = user.id
        let pendingImage = pendingImage(for: userId)

        if let row = try await profiles.fetchProfile(id: userId) {
            currentProfile = Profile(row)
            if let pendingImage {
                try await updateProfile(ProfileChanges(image: pendingImage))
            }
        } else {
            let name = user.name ?? (currentProfile.id == userId ? currentProfile.name : "")
            let row = ProfileRow(id: userId, name: name, email: user.email ?? "", image: pendingImage,
                                 firstTime: true, verified: user.isEmailConfirmed)
            try await profiles.createProfile(row)
            currentProfile = Profile(row)
        }
        setPendingImage(nil, for: userId)
    }

    /// Fetches the profile again (photo included) and replaces the local copy.
    /// Failures are logged; the screen keeps what it has.
    func refreshProfile() async {
        let id = currentProfile.id
        guard !id.isEmpty else { return }
        do {
            if let row = try await profiles.fetchProfile(id: id), currentProfile.id == id {
                currentProfile = Profile(row)
            }
        } catch {
            Logger.auth.error("Refreshing the profile failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// Saves `changes` and applies them to the local profile. Nothing is fetched
    /// back, so fields that weren't changed (like the photo) are left alone.
    /// - Throws: if the save fails, so callers don't assume it worked.
    func updateProfile(_ changes: ProfileChanges) async throws {
        let id = currentProfile.id
        do {
            try await profiles.updateProfile(id: id, changes)
        } catch {
            Logger.auth.error("Profile update failed: \(error.localizedDescription, privacy: .public)")
            throw error
        }
        if currentProfile.id == id {
            currentProfile = currentProfile.applying(changes)
        }
    }

    /// Confirms the email with the code from the confirmation email. A correct code
    /// also signs the user in.
    /// - Throws: an `AuthFailure` (`.invalidCode` for a wrong or expired code).
    func confirmEmail(code: String) async throws {
        let user = try await auth.verifyEmail(currentProfile.email, code: code)
        authState = .authenticated(user)
        try await finishEmailConfirmation(for: user)
    }

    /// Runs after the email is confirmed, by code or by the link: creates the profile row
    /// (and uploads the sign-up photo), then marks the profile as verified.
    func finishEmailConfirmation(for user: AuthUser) async throws {
        try await loadProfile(for: user)
        if !currentProfile.verified {
            try await updateProfile(ProfileChanges(verified: true))
        }
    }

    /// Signs in from an email link (confirmation or password recovery).
    func openSession(from url: URL) async throws -> AuthUser {
        let user = try await auth.openSession(from: url)
        authState = .authenticated(user)
        return user
    }

    /// Checks the stored session with the server at launch.
    func validateStoredSession() async -> SessionCheck {
        do {
            let user = try await auth.remoteUser()
            do {
                try await loadProfile(for: user)
            } catch {
                Logger.auth.error("Loading the profile at launch failed: \(String(describing: error), privacy: .public)")
            }
            return .valid
        } catch let error as URLError {
            Logger.auth.error("Session check failed (network): \(error.localizedDescription, privacy: .public)")
            return .unreachable
        } catch {
            // The server rejected the session, e.g. the account was deleted.
            return .invalid
        }
    }

    // MARK: Photo chosen at sign-up

    /// A photo picked on Create Account is uploaded once the user has a session,
    /// which may be after they confirm their email, possibly on a later launch.
    private static func pendingImageKey(_ userId: String) -> String { "pendingProfileImage.\(userId.lowercased())" }

    private func pendingImage(for userId: String) -> String? {
        UserDefaults.standard.string(forKey: Self.pendingImageKey(userId))
    }

    private func setPendingImage(_ image: String?, for userId: String) {
        UserDefaults.standard.set(image, forKey: Self.pendingImageKey(userId))
    }
    
    /// Always ends the local session, even if the server call fails (e.g. offline).
    func signOut() async {
        do {
            try await auth.signOut()
        } catch {
            Logger.auth.error("Sign-out request failed; clearing the local session anyway: \(error.localizedDescription, privacy: .public)")
        }
        authState = .unauthenticated
    }
    
    func clearProfile() {
        currentProfile = .empty
    }

    /// Permanently deletes the signed-in user's account, then ends the local session.
    ///
    /// Needs the `delete_user` database function from `docs/delete-account.sql`; until it
    /// exists the call throws and nothing is deleted.
    func deleteAccount() async throws {
        try await auth.deleteAccount()
        await signOut()
        clearProfile()
    }

    // MARK: - Saved profile

    private static let storedProfileKey = "storedProfile"

    /// The profile saved on this device by the last session, without the photo
    /// (photos are large and are fetched again when shown).
    var storedProfile: Profile? {
        guard let data = UserDefaults.standard.data(forKey: Self.storedProfileKey) else { return nil }
        return try? JSONDecoder().decode(Profile.self, from: data)
    }

    /// Loads the saved profile into `currentProfile`, e.g. when a stored session is restored
    /// at launch. Skipped if it belongs to a different user than the current session.
    func restoreStoredProfile() {
        guard let storedProfile else { return }
        if let sessionUserID = currentUser?.id,
           storedProfile.id.lowercased() != sessionUserID.lowercased() {
            return
        }
        currentProfile = storedProfile
    }

    /// Saves `currentProfile` as one Codable value whenever it changes, and removes it when cleared.
    private func persistProfile() {
        guard !currentProfile.id.isEmpty else {
            UserDefaults.standard.removeObject(forKey: Self.storedProfileKey)
            return
        }
        if let data = try? JSONEncoder().encode(currentProfile.withoutImage) {
            UserDefaults.standard.set(data, forKey: Self.storedProfileKey)
        }
    }

    /// Moves a profile saved under the old one-key-per-field scheme to the single
    /// stored value, so existing installs keep their signed-in profile.
    private static func migrateLegacyStoredProfile() {
        let defaults = UserDefaults.standard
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
    
    /// Reloads the current session into `authState` (after launch or an email link).
    func refreshSession() async {
        authState = await auth.currentSessionUser().map(AuthState.authenticated) ?? .unauthenticated
    }

    func resetPasswordFromRecoveryLink(newPassword: String) async throws {
        try await auth.updatePassword(newPassword)
    }

    func sendEmailVerification() async throws {
        try await auth.resendConfirmation(to: currentProfile.email)
    }

    func sendPasswordRecoveryEmail(email: String) async throws {
        try await auth.sendPasswordReset(to: email)
    }
}
