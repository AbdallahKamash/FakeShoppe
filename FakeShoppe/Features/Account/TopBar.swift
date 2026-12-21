//
//  TopBar.swift
//  FakeShoppe
//

import SwiftUI

struct TopBar: View {
    @State private var showSettings = DebugLaunch.opensSettings

    var body: some View {
        HStack {
            PFP { showSettings = true }
            CapsuleButton(title: "My Activity", fill: true)
            Spacer()
            CircleButton(icon: "barcode.viewfinder", label: "Scan barcode")
            CircleButton(icon: "line.3.horizontal", label: "Menu")
            CircleButton(icon: "gear", label: "Settings") { showSettings = true }
        }
        .padding(.horizontal)
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }
}
