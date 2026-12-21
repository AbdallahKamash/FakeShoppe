//
//  PFP.swift
//  FakeShoppe
//

import SwiftUI

struct PFP: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var isLoading: Bool = true
    /// Opens account settings (sign out lives there, behind a confirmation).
    var action: () -> Void = { }

    var body: some View {
        Button(action: action) {
            Group {
                if isLoading {
                    ProgressView().frame(width: 40, height: 40)
                } else {
                    if let img = authManager.profileImage {
                        Image(uiImage: img).resizable().scaledToFill()
                            .frame(width: 40, height: 40).clipShape(Circle())
                        
                    } else {
                        Image("artist21").resizable().scaledToFill()
                            .frame(width: 40, height: 40).clipShape(Circle())
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Circle())
        .accessibilityLabel("Account settings")
        .onAppear {
            Task {
                isLoading = true
                if authManager.currentProfile.image == nil {
                    _ = await authManager.fetchProfileImage(userId: authManager.currentProfile.id)
                }
                isLoading = false
            }
        }

    }
}
