//
//  SupabaseClientProvider.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import Foundation
import Supabase

/// Supabase project settings, read from Info.plist.
///
/// The values come from the app target's `SUPABASE_URL` and
/// `SUPABASE_PUBLISHABLE_KEY` build settings (Build Settings → User-Defined),
/// so pointing the app at another Supabase project is a configuration change,
/// and Debug and Release can use different projects.
/// The publishable key is meant to ship in the app; access control comes from RLS.
enum SupabaseConfig {
    static let url: URL = {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "SupabaseURL") as? String,
              let url = URL(string: value), url.host != nil else {
            fatalError("SupabaseURL is missing or invalid in Info.plist. Set the SUPABASE_URL build setting.")
        }
        return url
    }()

    static let publishableKey: String = {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "SupabasePublishableKey") as? String,
              !value.isEmpty, !value.hasPrefix("$(") else {
            fatalError("SupabasePublishableKey is missing in Info.plist. Set the SUPABASE_PUBLISHABLE_KEY build setting.")
        }
        return value
    }()
}

/// Builds the one Supabase client the app uses. Created at app start by
/// `AppEnvironment.live` and handed to the live services; nothing else holds it.
enum SupabaseClientProvider {
    static func makeClient() -> SupabaseClient {
        SupabaseClient(
            supabaseURL: SupabaseConfig.url,
            supabaseKey: SupabaseConfig.publishableKey,
            options: SupabaseClientOptions(
                auth: .init(emitLocalSessionAsInitialSession: true)
            )
        )
    }
}
