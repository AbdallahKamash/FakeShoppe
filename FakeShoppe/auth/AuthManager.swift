//
//  AuthManager.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import SwiftUI
import Combine
import Supabase
import os

enum AuthState: Equatable {
    case loading
    case authenticated(User)
    case unauthenticated
}

@MainActor
final class AuthManager: ObservableObject {
    
    @Published var authState: AuthState = .loading
    /// Set when a password-recovery link has signed the user in; the root view
    /// routes to Reset Password and clears it.
    @Published var pendingPasswordRecovery = false
    @Published var currentProfile: Profile = .empty {
        didSet {
            if currentProfile.image != oldValue.image {
                profileImage = base64StringToImage(currentProfile.image)
            }
            persistProfile()
        }
    }
    /// The decoded profile photo. Decoded once when the base64 string changes,
    /// so views don't decode a multi-MB string on every render.
    @Published private(set) var profileImage: UIImage?
    private var startupTask: Task<Void, Never>?

    init() {
        Self.migrateLegacyStoredProfile()
        startupTask = Task { [weak self] in
            await self?.loadInitialSession()
            self?.observeAuthChanges()
        }
    }
    
    private func loadInitialSession() async {
        do {
            let session = try await supabase.auth.session
            if session.isExpired {
                authState = .unauthenticated
            } else {
                authState = .authenticated(session.user)
            }
        } catch {
            authState = .unauthenticated
        }
    }
    
    /// Keeps the auth listener alive for the lifetime of the manager.
    /// The registration returned by `onAuthStateChange` cancels itself when it is deallocated,
    /// so the listener has to be held somewhere; a stored task over `authStateChanges` does that.
    private var authChangesTask: Task<Void, Never>?

    private func observeAuthChanges() {
        authChangesTask?.cancel()
        authChangesTask = Task { [weak self] in
            for await (event, session) in supabase.auth.authStateChanges {
                guard let self, !Task.isCancelled else { return }
                if event == .passwordRecovery {
                    self.pendingPasswordRecovery = true
                }
                if let session, !session.isExpired {
                    self.authState = .authenticated(session.user)
                } else {
                    self.authState = .unauthenticated
                }
            }
        }
    }
    
    /// Creates the account. The profile row is written once there is a session
    /// (see `loadProfile`), because the `profiles` rules only let users write their own row.
    ///
    /// - Returns: `true` if the user is signed in now; `false` if they must confirm their email first.
    /// - Throws: `AuthFailure.emailInUse` if the email already has an account.
    @discardableResult
    func signUp(email: String, password: String, name: String, image: String? = nil) async throws -> Bool {
        let response: AuthResponse
        do {
            response = try await supabase.auth.signUp(
                email: email,
                password: password,
                data: ["name": .string(name)],
                redirectTo: URL(string: "FakeShoppe://signup")
            )
        } catch {
            throw AuthFailure(error)
        }

        // With "Confirm email" on, Supabase answers a sign-up for an existing email with a
        // stand-in user that has no identities, instead of an error.
        if response.user.identities?.isEmpty == true {
            throw AuthFailure.emailInUse
        }

        let userId = response.user.id.uuidString
        setPendingImage(image, for: userId)
        // Kept on the device so Verify Email can show the address and photo before sign-in.
        currentProfile = Profile(id: userId, name: name, email: email, image: image, firstTime: true, verified: false)

        guard response.session != nil else { return false }
        authState = .authenticated(response.user)
        try await loadProfile(for: response.user)
        return true
    }

    /// Signs in, then loads (or first creates) the user's profile.
    /// - Throws: an `AuthFailure`.
    func signIn(email: String, password: String) async throws {
        let session: Session
        do {
            session = try await supabase.auth.signIn(email: email, password: password)
        } catch {
            throw AuthFailure(error)
        }
        authState = .authenticated(session.user)
        try await loadProfile(for: session.user)
    }

    /// Loads the signed-in user's profile into `currentProfile`, creating the row if it
    /// doesn't exist yet (the first sign-in after sign-up), and uploads a photo chosen at sign-up.
    func loadProfile(for user: User) async throws {
        let userId = user.id.uuidString
        struct Row: Decodable { let id: String; let name: String; let email: String; let firstTime: Bool; let verified: Bool }

        let response = try await supabase
            .from("profiles")
            .select("id, name, email, firstTime, verified")
            .eq("id", value: userId)
            .execute()
        let rows = try JSONDecoder().decode([Row].self, from: response.data)

        let pendingImage = pendingImage(for: userId)
        if let row = rows.first {
            currentProfile = Profile(id: row.id, name: row.name, email: row.email, image: currentProfile.id == userId ? currentProfile.image : nil, firstTime: row.firstTime, verified: row.verified)
            if let pendingImage {
                try await updateProfile(userId: userId, name: nil, image: pendingImage, verified: nil, firstTime: nil)
            }
        } else {
            let name = user.userMetadata["name"]?.stringValue
                ?? (currentProfile.id == userId ? currentProfile.name : "")
            let verified = user.emailConfirmedAt != nil
            // Does nothing if the row appeared meanwhile (the launch check and the email link
            // can both get here on a cold launch from the link).
            try await supabase
                .from("profiles")
                .upsert([
                    "id": userId,
                    "name": name,
                    "email": user.email ?? "",
                    "image": pendingImage,
                    "firstTime": "true",
                    "verified": verified ? "true" : "false"
                ], onConflict: "id", ignoreDuplicates: true)
                .execute()
            currentProfile = Profile(id: userId, name: name, email: user.email ?? "", image: pendingImage, firstTime: true, verified: verified)
        }
        setPendingImage(nil, for: userId)
        if currentProfile.image == nil {
            _ = await fetchProfileImage(userId: userId)
        }
    }

    /// Confirms the email with the code from the confirmation email. A correct code
    /// also signs the user in.
    /// - Throws: an `AuthFailure` (`.invalidCode` for a wrong or expired code).
    func confirmEmail(code: String) async throws {
        let response: AuthResponse
        do {
            // `.email` is Supabase's type for emailed codes; for an unconfirmed user it confirms the sign-up.
            response = try await supabase.auth.verifyOTP(email: currentProfile.email, token: code, type: .email)
        } catch {
            throw AuthFailure(error)
        }
        authState = .authenticated(response.user)
        try await finishEmailConfirmation(for: response.user)
    }

    /// Runs after the email is confirmed, by code or by the link: creates the profile row
    /// (and uploads the sign-up photo), then marks the profile as verified.
    func finishEmailConfirmation(for user: User) async throws {
        try await loadProfile(for: user)
        if !currentProfile.verified {
            try await updateProfile(userId: user.id.uuidString, name: nil, image: nil, verified: true, firstTime: nil)
        }
    }

    /// Checks the stored session with the server at launch.
    func validateStoredSession() async -> SessionCheck {
        do {
            let user = try await supabase.auth.user()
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
            try await supabase.auth.signOut()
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
        try await supabase.rpc("delete_user").execute()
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
        if let sessionUserID = currentUser()?.id.uuidString,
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
        do {
            let session = try await supabase.auth.session
            guard !session.isExpired else {
                authState = .unauthenticated
                return
            }
            
            authState = .authenticated(session.user)
        } catch {
            authState = .unauthenticated
        }
    }
    
    func resetPasswordFromRecoveryLink(newPassword: String) async throws {
        try await supabase.auth.update(
            user: UserAttributes(password: newPassword)
        )
    }
    
    func currentUser() -> User? {
        supabase.auth.currentUser
    }
    
    func sendEmailVerification() async throws {
        try await supabase.auth.resend(
            email: currentProfile.email,
            type: .signup,
            emailRedirectTo: URL(string: "FakeShoppe://signup")
        )
    }
    
    func sendPasswordRecoveryEmail(email: String) async throws {
        try await supabase.auth.resetPasswordForEmail(
            email,
            redirectTo: URL(string: "FakeShoppe://recovery")
        )
    }
    
    func fetchProfileByID(_ userId: String) async -> Profile? {
        do {
            let response = try await supabase
                .from("profiles")
                .select("id, name, email, firstTime, verified")
                .eq("id", value: userId)
                .single()
                .execute()
            
            var profile = try JSONDecoder().decode(Profile.self, from: response.data)
            profile = Profile(
                id: profile.id,
                name: profile.name,
                email: profile.email,
                image: nil,
                firstTime: profile.firstTime,
                verified: profile.verified
            )
            self.currentProfile = profile
            return profile
        } catch {
            // A decoding error here usually means the column types don't match Profile (audit 0.1).
            Logger.auth.error("Fetching the profile by id failed: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    func fetchProfileImage(userId: String) async -> String? {
        do {
            let response = try await supabase
                .from("profiles")
                .select("image")
                .eq("id", value: userId)
                .single()
                .execute()
            
            struct ImageResult: Codable {
                let image: String?
            }
            
            let result = try JSONDecoder().decode(ImageResult.self, from: response.data)
            
            self.currentProfile = Profile(
                id: self.currentProfile.id,
                name: self.currentProfile.name,
                email: self.currentProfile.email,
                image: result.image,
                firstTime: self.currentProfile.firstTime,
                verified: self.currentProfile.verified
            )
            
            return result.image
        } catch {
            // A decoding error here usually means the column types don't match Profile (audit 0.1).
            Logger.auth.error("Fetching the profile image failed: \(String(describing: error), privacy: .public)")
            return nil
        }
    }
    
    /// Throws if the update fails, so callers don't assume it worked.
    func updateProfile(userId: String, name: String?, image: String?, verified: Bool?, firstTime: Bool?) async throws {
        var updates: [String: String?] = [:]
        if let name { updates["name"] = name }
        if let image { updates["image"] = image }
        if let verified { updates["verified"] = verified ? "true" : "false" }
        if let firstTime { updates["firstTime"] = firstTime ? "true" : "false" }
        
        do {
            try await supabase
                .from("profiles")
                .update(updates)
                .eq("id", value: userId)
                .execute()
        } catch {
            Logger.auth.error("Profile update failed: \(error.localizedDescription, privacy: .public)")
            throw error
        }
        
        _ = await fetchProfileByID(userId)
    }
    
    func isEmailConfirmed() async -> Bool {
        guard let user = supabase.auth.currentUser else {
            return false
        }
        return user.confirmedAt != nil
    }
}

/// The result of checking a stored session with the server at launch.
enum SessionCheck: Equatable {
    case valid
    /// The server rejected it (signed out elsewhere, or the account was deleted).
    case invalid
    /// No answer (offline, timeout): keep the session and the cached profile.
    case unreachable
}

/// Sign-in and sign-up errors the screens show differently, matched on Supabase's error codes.
enum AuthFailure: Error, Equatable, LocalizedError {
    case wrongCredentials
    case emailNotConfirmed
    case emailInUse
    /// A confirmation code that is wrong or has expired (Supabase reports both as expired).
    case invalidCode
    case weakPassword
    case tooManyRequests
    case other(String)

    init(_ error: Error) {
        if let failure = error as? AuthFailure { self = failure; return }
        guard let authError = error as? AuthError else {
            self = .other(error.localizedDescription)
            return
        }
        switch authError.errorCode {
        case .invalidCredentials: self = .wrongCredentials
        case .emailNotConfirmed: self = .emailNotConfirmed
        case .userAlreadyExists, .emailExists: self = .emailInUse
        case .otpExpired: self = .invalidCode
        case .weakPassword: self = .weakPassword
        case .overEmailSendRateLimit, .overRequestRateLimit: self = .tooManyRequests
        default: self = .other(authError.message)
        }
    }

    var errorDescription: String? {
        switch self {
        case .wrongCredentials: "Incorrect email or password."
        case .emailNotConfirmed: "Please verify your email to continue."
        case .emailInUse: "Email already in use."
        case .invalidCode: "That code is wrong or has expired. Check the latest email, or send a new code."
        case .weakPassword: Validation.weakPasswordMessage
        case .tooManyRequests: "Too many attempts. Please wait a minute and try again."
        case .other(let message): message
        }
    }
}
