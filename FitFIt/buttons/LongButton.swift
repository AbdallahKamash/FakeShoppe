//
//  LongButton.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

struct LongButton: View {
    var text = ""
    var fill = true
    var action: () -> Void = { }
    
    var body: some View {
        Button {
            action()
        } label: {
            RoundedRectangle(cornerRadius: 16).frame(height: 61).overlay {
                Text(text)
                    .font(Font.nunitoSans(fill ? 22 : 15).weight(.regular)).foregroundStyle(fill ? .white : .black)
            }.foregroundStyle(fill ? Color.bluePure : .clear)
        }
    }
}

#Preview {
    LongButton(text: "Hello World")
}
