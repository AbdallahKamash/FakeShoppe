//
//  PFP.swift
//  FakeShoppe
//

import SwiftUI

/// The signed-in account's photo as a button. In the Profile toolbar it opens Settings.
struct PFP: View {
    @Environment(ProfileStore.self) private var profileStore
    @State private var isLoading: Bool = true
    /// The photo's diameter. The tappable area is at least 44 pt either way.
    var size: CGFloat = 40
    /// Opens account settings (sign out lives there, behind a confirmation).
    var action: () -> Void = { }

    var body: some View {
        Button(action: action) {
            Group {
                if isLoading {
                    ProgressView()
                } else if let img = profileStore.image {
                    Image(uiImage: img).resizable().scaledToFill()
                } else {
                    Image(.artist21).resizable().scaledToFill()
                }
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Circle())
        .accessibilityLabel("Account settings")
        .onAppear {
            Task {
                isLoading = true
                if profileStore.image == nil {
                    await profileStore.refresh()
                }
                isLoading = false
            }
        }
    }
}
