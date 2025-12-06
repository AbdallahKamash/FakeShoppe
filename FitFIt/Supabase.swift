//
//  Supabase.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import SwiftUI
import Supabase

let anonkey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZnenJhaXlveWJsY2Z1emd1dGNjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQ4NTY5NjcsImV4cCI6MjA4MDQzMjk2N30.mgiHHbD-q7G9JR23v995NqVq9DG2nczst5ji32FshoM"

let supabase = SupabaseClient(
  supabaseURL: URL(string: "https://vgzraiyoyblcfuzgutcc.supabase.co")!,
  supabaseKey: "sb_publishable_EBGW45MPXmEgF1gqODJw9Q_cCDPKKjO"
)

func signUpUser(email: String, password: String, name: String, image: String? = nil) async {
    _ = try? await supabase.auth.signUp(email: email, password: password)
    _ = try? await supabase.from("profiles").insert([
        "id": supabase.auth.currentUser?.id.uuidString ?? UUID().uuidString,
        "name": name,
        "email": email,
        "image": image
    ]).execute()
}

func checkIfEmailExists(email: String) async -> Bool {
    let response = try? await supabase
        .from("profiles")
        .select("id")
        .eq("email", value: email)
        .single()
        .execute()
    
    return response?.data != nil
}

func signInUser(email: String, password: String) async -> User? {
    let authResponse = try? await supabase.auth.signIn(email: email, password: password)
    return authResponse?.user
}

func signOutUser() async {
    try? await supabase.auth.signOut()
}

func getCurrentUser() -> User? {
    return supabase.auth.currentUser
}

struct Profile: Codable {
    let id: String
    let name: String
    let email: String
    let image: String?
}

func fetchProfile(userId: String) async -> Profile? {
    do {
        let response = try await supabase
            .from("profiles")
            .select("*")
            .eq("id", value: userId)
            .single()
            .execute()
        
        // Decode the data directly
        let profile = try JSONDecoder().decode(Profile.self, from: response.data)
        return profile
    } catch {
        print("Error fetching profile:", error)
        return nil
    }
}

func updateProfile(userId: String, name: String?, image: String?) async {
    var updates: [String: String?] = [:]
    if let name = name { updates["name"] = name }
    if let image = image { updates["image"] = image }
    _ = try? await supabase.from("profiles").update(updates).eq("id", value: userId).execute()
}

func resetPassword(email: String) async {
    try? await supabase.auth.resetPasswordForEmail(email)
}
