//
//  SearchView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 10/12/2025.
//

import SwiftUI

struct SearchView: View {
    var body: some View {
        ContentUnavailableView(
            "Search is coming soon",
            systemImage: "magnifyingglass",
            description: Text("You'll be able to search every item in the shop here.")
        )
    }
}

#Preview {
    SearchView()
}
