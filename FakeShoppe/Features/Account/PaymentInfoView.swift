//
//  PaymentInfoView.swift
//  FakeShoppe
//

import SwiftUI

struct PaymentInfoView: View {
    var body: some View {
        EmptyStateView(title: String(localized: "No cards to manage"), systemImage: "creditcard",
                       message: String(localized: "FakeShoppe is a demo. At checkout you use a test card such as \(DemoCard.example). Nothing is charged, and card numbers are never saved."))
            .background(Color.ground)
            .navigationTitle("Payment")
            .navigationBarTitleDisplayMode(.inline)
    }
}
