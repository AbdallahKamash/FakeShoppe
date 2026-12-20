//
//  Supabase.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import SwiftUI
import Combine
import Supabase

let supabase = SupabaseClient(
    supabaseURL: URL(string: "https://bpsowhqurvvshfifqmat.supabase.co")!,
    supabaseKey: "sb_publishable_SKXfpcEhQJsh1160322XEQ_W3vvKXBo",
    options: SupabaseClientOptions(
        auth: .init(
            emitLocalSessionAsInitialSession: true
        )
    )
)

enum AuthState: Equatable {
    case loading
    case authenticated(User)
    case unauthenticated
}

@MainActor
final class AuthManager: ObservableObject {
    
    @Published var authState: AuthState = .loading
    @Published var currentProfile: Profile = Profile(id: "", name: "", email: "", image: nil, firstTime: true, verified: false) {
        didSet {
            if currentProfile.image != oldValue.image {
                profileImage = base64StringToImage(currentProfile.image)
            }
        }
    }
    /// The decoded profile photo. Decoded once when the base64 string changes,
    /// so views don't decode a multi-MB string on every render.
    @Published private(set) var profileImage: UIImage?
    @AppStorage("storedProfileId") var storedProfileId: String = ""
    @AppStorage("storedProfileName") var storedProfileName: String = ""
    @AppStorage("storedProfileEmail") var storedProfileEmail: String = ""
    @AppStorage("storedProfileImage") var storedProfileImage: String = ""
    @AppStorage("storedProfileFirstTime") var storedProfileFirstTime: Bool = true
    @AppStorage("storedProfileVerified") var storedProfileVerified: Bool = false
    
    init() {
        Task {
            await loadInitialSession()
            observeAuthChanges()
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
            for await (_, session) in supabase.auth.authStateChanges {
                guard let self, !Task.isCancelled else { return }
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
    
    func signOut() async {
        try? await supabase.auth.signOut()
        authState = .unauthenticated
    }
    
    func clearProfile() {
        currentProfile = Profile(id: "", name: "", email: "", image: nil, firstTime: true, verified: false)
        storedProfileId = ""
        storedProfileName = ""
        storedProfileEmail = ""
        storedProfileImage = ""
        storedProfileFirstTime = true
        storedProfileVerified = false
    }
    
    func handleRecoverySession() async {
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
        try? await supabase.auth.resend(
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
            await MainActor.run {
                self.currentProfile = profile
                self.storedProfileId = profile.id
                self.storedProfileName = profile.name
                self.storedProfileEmail = profile.email
                self.storedProfileImage = profile.image ?? ""
                self.storedProfileFirstTime = profile.firstTime
                self.storedProfileVerified = profile.verified
            }
            return profile
        } catch {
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
            
            await MainActor.run {
                self.currentProfile = Profile(
                    id: self.currentProfile.id,
                    name: self.currentProfile.name,
                    email: self.currentProfile.email,
                    image: result.image,
                    firstTime: self.currentProfile.firstTime,
                    verified: self.currentProfile.verified
                )
                self.storedProfileImage = result.image ?? ""
            }
            
            return result.image
        } catch {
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
            await MainActor.run {
                self.currentProfile = profile
                self.storedProfileId = profile.id
                self.storedProfileName = profile.name
                self.storedProfileEmail = profile.email
                self.storedProfileImage = profile.image ?? ""
                self.storedProfileFirstTime = profile.firstTime
                self.storedProfileVerified = profile.verified
            }
            return profile
        } catch {
            return nil
        }
    }
    
    func getUserIdByEmail(_ email: String) async -> String? {
        do {
            let response = try await supabase
                .from("profiles")
                .select("id")
                .eq("email", value: email)
                .single()
                .execute()
            
            struct IdResult: Codable { let id: String }
            let result = try JSONDecoder().decode(IdResult.self, from: response.data)
            return result.id
        } catch {
            return nil
        }
    }
    
    func updateProfile(userId: String, name: String?, image: String?, verified: Bool?, firstTime: Bool?) async {
        var updates: [String: String?] = [:]
        if let name { updates["name"] = name }
        if let image { updates["image"] = image }
        if let verified { updates["verified"] = verified ? "true" : "false" }
        if let firstTime { updates["firstTime"] = firstTime ? "true" : "false" }
        
        _ = try? await supabase
            .from("profiles")
            .update(updates)
            .eq("id", value: userId)
            .execute()
        
        _ = await fetchProfileByID(userId)
    }
    
    func resetPassword(email: String) async {
        try? await supabase.auth.resetPasswordForEmail(email)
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

struct Profile: Codable, Hashable, Equatable {
    let id: String
    let name: String
    let email: String
    let image: String?
    let firstTime: Bool
    let verified: Bool
}

func imageToBase64String(_ img: UIImage?) -> String? {
    guard let image = img,
          let data = image.jpegData(compressionQuality: 0.8)
    else { return nil }
    return data.base64EncodedString()
}

func base64StringToImage(_ base64: String?) -> UIImage? {
    guard let base64 = base64,
          let data = Data(base64Encoded: base64)
    else { return nil }
    
    return UIImage(data: data)
}

func firstName(_ sentence: String) -> String {
    let words = sentence.split(separator: " ")
    guard let first = words.first else { return "" }
    return first.prefix(1).uppercased() + first.dropFirst()
}

func lastName(_ sentence: String) -> String {
    let words = sentence.split(separator: " ")
    guard let last = words.last else { return "" }
    return last.prefix(1).uppercased() + last.dropFirst()
}
