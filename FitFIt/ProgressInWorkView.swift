//
//  ProgressInWorkView.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 7/12/2025.
//

import SwiftUI

struct ProgressInWorkView<Value: Equatable>: View {
    @Binding var val: Value

    var body: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                .scaleEffect(2)
                .animation(.snappy, value: val)
        }
    }
}

#Preview {
    ProgressInWorkView(val: .constant(true))
}
