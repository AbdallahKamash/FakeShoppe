//
//  SupabaseClient+Config.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import Foundation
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
