//
//  SideTitle.swift
//  FakeShoppe
//

import SwiftUI

struct SideTitle: View {
    let title: String
    let size: CGFloat
    
    var body: some View {
        Text(title)
            .font(size >= 28 ? .screenTitle : .section)
            .frame(alignment: .leading)
            .padding(.leading)
            .padding(.vertical)
    }
}
