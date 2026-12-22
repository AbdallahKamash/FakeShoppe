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
    func signUp(email: String, password: String, name: String, photo: Data? = nil) async throws -> Bool {
        let result = try await session.signUp(email: email, password: password, name: name)
        profiles.setPendingPhoto(photo, for: result.user.id)
        // Kept on the device so Verify Email can show the address and photo before sign-in.
        profiles.profile = Profile(id: result.user.id, name: name, email: email, avatarPath: nil,
                                   firstTime: true, verified: false)
        profiles.showPhoto(photo)
        guard result.isSignedIn else { return false }
        try await profiles.load(for: result.user)
        return true
    }

    /// Signs in, then loads the profile.
    /// - Returns: the signed-in user's profile.
    /// - Throws: an `AuthFailure`.
    @discardableResult
    func signIn(email: String, password: String) async throws -> Profile {
        let user = try await session.signIn(email: email, password: password)
        try await profiles.load(for: user)
        return profiles.profile
    }

    /// Confirms the email with the emailed code, which also signs in.
    /// - Returns: the confirmed user's profile.
    /// - Throws: an `AuthFailure` (`.invalidCode` for a wrong or expired code).
    @discardableResult
    func confirmEmail(code: String) async throws -> Profile {
        let user = try await session.verifyEmail(profiles.profile.email, code: code)
        try await finishEmailConfirmation(for: user)
        return profiles.profile
    }

    /// Runs after the email is confirmed, by code or by the link: loads the profile
    /// (the server has already marked it verified) and uploads the sign-up photo.
    func finishEmailConfirmation(for user: AuthUser) async throws {
        try await profiles.load(for: user)
    }

    /// Opens an email link (see `DeepLink`): signs in with it, then either flags a
    /// password reset or finishes confirming the email.
    func openEmailLink(_ link: DeepLink, url: URL) async -> EmailLinkOutcome {
        // Shop links never come here (AppWindow sends them to the router).
        guard link.isEmailLink else { return .linkFailed(link) }
        let user: AuthUser
        do {
            user = try await session.openSession(from: url)
        } catch {
            Logger.deepLinks.error("Opening an email link failed: \(String(describing: error), privacy: .private)")
            return .linkFailed(link)
        }
        switch link {
        case .passwordRecovery:
            // The root view routes to Reset Password once it is ready. Supabase also
            // emits .passwordRecovery for implicit-flow links; PKCE links don't, so set it here.
            session.pendingPasswordRecovery = true
            return .passwordRecovery
        case .signupConfirmation:
            do {
                try await finishEmailConfirmation(for: user)
                return .emailConfirmed(firstTime: profiles.profile.firstTime, profileSaved: true)
            } catch {
                Logger.auth.error("Saving the profile after confirmation failed: \(String(describing: error), privacy: .public)")
                return .emailConfirmed(firstTime: profiles.profile.firstTime, profileSaved: false)
            }
        case .product, .collection, .order, .bag, .shop, .sale, .scan, .search:
            return .linkFailed(link) // Ruled out by the guard above.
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
        } catch AuthFailure.sessionEnded {
            // The server rejected the session, e.g. the account was deleted.
            return .invalid
        } catch {
            // Offline, a timeout or a server fault: none of these mean the session is bad.
            Logger.auth.error("Session check got no answer: \(String(describing: error), privacy: .public)")
            return .unreachable
        }
    }

    /// Saves a new password for the user a recovery link signed in, then loads their
    /// profile so they carry on signed in.
    /// - Returns: their profile.
    @discardableResult
    func setNewPassword(_ password: String) async throws -> Profile {
        try await session.updatePassword(password)
        let user = try await session.remoteUser()
        try await profiles.load(for: user)
        return profiles.profile
    }

    /// Runs before the session ends, for what the server only accepts from a signed-in user.
    @ObservationIgnored var willSignOut: () async -> Void = {}

    /// Ends the session and forgets the profile on this device.
    func signOut() async {
        await willSignOut()
        await session.signOut()
        profiles.clear()
    }

    /// Permanently deletes the account (`delete_user`, see supabase/migrations), then
    /// signs out and forgets it on this device.
    /// Deletes the photo, then the account and everything the server keeps for it.
    /// If the photo can't be deleted, the account is left alone so the user can try again.
    func deleteAccount() async throws {
        try await profiles.deletePhoto()
        try await session.deleteAccount()
        await signOut()
        profiles.forgetLastAccount()
    }

    func resendConfirmation() async throws {
        try await session.resendConfirmation(to: profiles.profile.email)
    }

    /// Sends a new code to `email` and keeps it on the device, so Verify Email shows
    /// the address while the user isn't signed in yet.
    func resendConfirmation(to email: String) async throws {
        try await session.resendConfirmation(to: email)
        if profiles.profile.email.caseInsensitiveCompare(email) != .orderedSame {
            profiles.profile = Profile(id: "", name: profiles.lastAccount?.name ?? "", email: email,
                                       avatarPath: nil, firstTime: true, verified: false)
        }
    }
}
