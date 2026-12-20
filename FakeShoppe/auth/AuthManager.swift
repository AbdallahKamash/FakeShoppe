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
    
    func signUp(email: String, password: String, name: String, image: String? = nil) async throws {
        let response = try await supabase.auth.signUp(
            email: email,
            password: password,
            redirectTo: URL(string: "FakeShoppe://signup")
        )
        
        let userId = response.user.id.uuidString
        
        try await supabase
            .from("profiles")
            .insert([
                "id": userId,
                "name": name,
                "email": email,
                "image": image,
                "firstTime": "true",
                "verified": "false"
            ])
            .execute()
        
        authState = .authenticated(response.user)
        
        if let userId = response.user.id.uuidString as String? {
            _ = await fetchProfileByID(userId)
            _ = await fetchProfileImage(userId: userId)
        }
    }
    
    func signIn(email: String, password: String) async throws {
        let response = try await supabase.auth.signIn(
            email: email,
            password: password
        )
        
        authState = .authenticated(response.user)
        if let userId = response.user.id.uuidString as String? {
            if currentProfile.id != userId {
                _ = await fetchProfileByID(userId)
                _ = await fetchProfileImage(userId: userId)
            }
        }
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
    
    func isEmailVerified(_ email: String) async -> Bool {
        if let i = await fetchProfileByEmail(email) {
            return i.verified == true
        }
        return false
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
    
    func fetchProfileByEmail(_ email: String) async -> Profile? {
        do {
            let response = try await supabase
                .from("profiles")
                .select("*")
                .eq("email", value: email)
                .single()
                .execute()
            
            var profile = try JSONDecoder().decode(Profile.self, from: response.data)
            profile = Profile(
                id: profile.id,
                name: profile.name,
                email: profile.email,
                image: profile.image,
                firstTime: profile.firstTime,
                verified: profile.verified
            )
            self.currentProfile = profile
            return profile
        } catch {
            // A decoding error here usually means the column types don't match Profile (audit 0.1).
            Logger.auth.error("Fetching the profile by email failed: \(String(describing: error), privacy: .public)")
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
    
    /// Looks up whether a profile exists for `email`.
    /// Returns `.failed` on network or server errors, so callers can tell
    /// "no such account" apart from "couldn't check".
    func checkIfEmailExists(_ email: String) async -> EmailLookupResult {
        struct IdRow: Decodable { let id: String }
        do {
            let response = try await supabase
                .from("profiles")
                .select("id")
                .eq("email", value: email)
                .limit(1)
                .execute()
            
            let rows = try JSONDecoder().decode([IdRow].self, from: response.data)
            return rows.isEmpty ? .notFound : .exists
        } catch {
            Logger.auth.error("Email lookup failed: \(String(describing: error), privacy: .public)")
            return .failed
        }
    }
    
    func isEmailConfirmed() async -> Bool {
        guard let user = supabase.auth.currentUser else {
            return false
        }
        return user.confirmedAt != nil
    }
}

enum EmailLookupResult: Equatable {
    case exists
    case notFound
    /// The lookup itself failed (offline, timeout, server error).
    case failed
}
