//
//  MyOrdersButtons.swift
//  FakeShoppe
//

import SwiftUI

struct MyOrdersButtons: View {
    var body: some View {
        HStack {
            Spacer()
            CapsuleButton(title: "To Pay")
            Spacer()
            CapsuleButton(title: "To Receive", notif: true)
            Spacer()
            CapsuleButton(title: "To Review")
            Spacer()
        }.padding(.horizontal)
    }
}
