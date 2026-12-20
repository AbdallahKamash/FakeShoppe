//
//  CartView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 10/12/2025.
//

import SwiftUI

struct CartView: View {
    var body: some View {
        ContentUnavailableView(
            "Your cart is empty",
            systemImage: "cart",
            description: Text("Items you add to your cart will show up here.")
        )
    }
}

#Preview {
    CartView()
}
