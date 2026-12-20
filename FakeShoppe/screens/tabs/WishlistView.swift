//
//  WishlistView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 10/12/2025.
//

import SwiftUI

struct WishlistView: View {
    var body: some View {
        ContentUnavailableView(
            "No saved items yet",
            systemImage: "heart",
            description: Text("Tap the heart on an item to save it here.")
        )
    }
}

#Preview {
    WishlistView()
}
