//
//  Supabase.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import SwiftUI
import Combine
import Supabase

let supabase = SupabaseClient(
    supabaseURL: URL(string: "https://vgzraiyoyblcfuzgutcc.supabase.co")!,
    supabaseKey: "sb_publishable_EBGW45MPXmEgF1gqODJw9Q_cCDPKKjO",
    options: SupabaseClientOptions(
        auth: .init(
            emitLocalSessionAsInitialSession: true
        )
    )
)

enum AuthState {
    case loading
    case authenticated(User)
    case unauthenticated
}

@MainActor
final class AuthManager: ObservableObject {
    
    @Published var authState: AuthState = .loading
    @Published var currentProfile: Profile = Profile(id: "", name: "", email: "", image: nil)
    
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
        
    private func observeAuthChanges() {
        Task {
            await supabase.auth.onAuthStateChange { [weak self] (event: AuthChangeEvent, session: Session?) in
                guard let self else { return }

                Task { @MainActor in
                    if let session {
                        if session.isExpired {
                            self.authState = .unauthenticated
                        } else {
                            self.authState = .authenticated(session.user)
                        }
                    } else {
                        self.authState = .unauthenticated
                    }
                }
            }
        }
    }
        
    func signUp(email: String, password: String, name: String, image: String? = nil) async throws {
        let response = try await supabase.auth.signUp(
            email: email,
            password: password
        )
        
        let userId = response.user.id.uuidString
        
        try await supabase
            .from("profiles")
            .insert([
                "id": userId,
                "name": name,
                "email": email,
                "image": image
            ])
            .execute()
    }
    
    func signIn(email: String, password: String) async throws {
        let response = try await supabase.auth.signIn(
            email: email,
            password: password
        )
        
        authState = .authenticated(response.user)
        
        // Fetch and store profile
        if let userId = response.user.id.uuidString as String? {
            _ = await fetchProfile(userId: userId)
        }
    }
    
    func signOut() async {
        try? await supabase.auth.signOut()
        authState = .unauthenticated
    }
    
    func sendPasswordRecoveryEmail(email: String) async throws {
        try await supabase.auth.resetPasswordForEmail(
            email,
            redirectTo: URL(string: "fitfit://recovery")
        )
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
    
    func fetchProfile(userId: String) async -> Profile? {
        do {
            let response = try await supabase
                .from("profiles")
                .select("*")
                .eq("id", value: userId)
                .single()
                .execute()
            
            let profile = try JSONDecoder().decode(Profile.self, from: response.data)
            // Store it globally in AuthManager
            await MainActor.run {
                self.currentProfile = profile
            }
            return profile
        } catch {
            print("Fetch profile error:", error)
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
            print("Error fetching userId for email:", error)
            return nil
        }
    }

    func updateProfile(userId: String, name: String?, image: String?) async {
        var updates: [String: String?] = [:]
        if let name { updates["name"] = name }
        if let image { updates["image"] = image }
        
        _ = try? await supabase
            .from("profiles")
            .update(updates)
            .eq("id", value: userId)
            .execute()
    }

    func resetPassword(email: String) async {
        do {
            try await supabase.auth.resetPasswordForEmail(email)
        } catch {
            print("Reset password error:", error)
        }
    }
    
    func checkIfEmailExists(_ email: String) async -> Bool {
        do {
            let response = try await supabase
                .from("profiles")
                .select("id")
                .eq("email", value: email)
                .single()
                .execute()
            
            return !response.data.isEmpty
        } catch {
            return false
        }
    }
}

struct Profile: Codable, Hashable, Equatable {
    let id: String
    let name: String
    let email: String
    let image: String?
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
    return words.first.map { String($0) } ?? ""
}

func lastName(_ sentence: String) -> String {
    let words = sentence.split(separator: " ")
    return words.last.map { String($0) } ?? ""
}
