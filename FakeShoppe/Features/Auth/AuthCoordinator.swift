//
//  AuthCoordinator.swift
//  FakeShoppe
//

import Foundation
import os

/// The account flows that touch both the session and the profile, such as
/// signing in and then loading the profile. Holds no state of its own.
@MainActor
@Observable
final class AuthCoordinator {
    private let session: SessionStore
    private let profiles: ProfileStore

    init(session: SessionStore, profiles: ProfileStore) {
        self.session = session
        self.profiles = profiles
    }

    /// Creates the account. The profile row is written once there is a session,
    /// because the `profiles` rules only let users write their own row.
    ///
    /// - Returns: `true` if the user is signed in now; `false` if they must confirm their email first.
    /// - Throws: `AuthFailure.emailInUse` if the email already has an account.
    @discardableResult
    func signUp(email: String, password: String, name: String, image: String? = nil) async throws -> Bool {
        let result = try await session.signUp(email: email, password: password, name: name)
        profiles.setPendingImage(image, for: result.user.id)
        // Kept on the device so Verify Email can show the address and photo before sign-in.
        profiles.profile = Profile(id: result.user.id, name: name, email: email, image: image,
                                   firstTime: true, verified: false)
        guard result.isSignedIn else { return false }
        try await profiles.load(for: result.user)
        return true
    }

    /// Signs in, then loads (or first creates) the profile.
    /// - Throws: an `AuthFailure`.
    func signIn(email: String, password: String) async throws {
        let user = try await session.signIn(email: email, password: password)
        try await profiles.load(for: user)
    }

    /// Confirms the email with the emailed code, which also signs in.
    /// - Throws: an `AuthFailure` (`.invalidCode` for a wrong or expired code).
    func confirmEmail(code: String) async throws {
        let user = try await session.verifyEmail(profiles.profile.email, code: code)
        try await finishEmailConfirmation(for: user)
    }

    /// Runs after the email is confirmed, by code or by the link: creates the profile
    /// row (and uploads the sign-up photo), then marks the profile as verified.
    func finishEmailConfirmation(for user: AuthUser) async throws {
        try await profiles.load(for: user)
        if !profiles.profile.verified {
            try await profiles.update(ProfileChanges(verified: true))
        }
    }

    /// Checks the stored session with the server at launch and loads the profile.
    func validateStoredSession() async -> SessionCheck {
        do {
            let user = try await session.remoteUser()
            do {
                try await profiles.load(for: user)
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

    /// Ends the session and forgets the profile on this device.
    func signOut() async {
        await session.signOut()
        profiles.clear()
    }

    /// Permanently deletes the account, then signs out.
    ///
    /// Needs the `delete_user` database function from `docs/delete-account.sql`;
    /// until it exists the call throws and nothing is deleted.
    func deleteAccount() async throws {
        try await session.deleteAccount()
        await signOut()
    }

    func resendConfirmation() async throws {
        try await session.resendConfirmation(to: profiles.profile.email)
    }
}
