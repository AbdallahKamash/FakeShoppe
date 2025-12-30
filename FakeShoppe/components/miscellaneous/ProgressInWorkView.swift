//
//  ProgressInWorkView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 7/12/2025.
//

import SwiftUI

struct ProgressInWorkView<Value: Equatable>: View {
    var val: Value

    var body: some View {
        ZStack {
            Color.primary.opacity(0.4).ignoresSafeArea()
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: Color.invertedPrimary))
                .scaleEffect(2)
                .animation(.snappy, value: val)
        }
    }
}
