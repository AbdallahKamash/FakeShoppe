//
//  CapsuleText.swift
//  FakeShoppe
//

import SwiftUI

struct CapsuleText: View {
    let title: String
    var fill: Bool = false
    var notif: Bool = false
    var body: some View {
        Text(title).font(.callout.weight(.semibold)).foregroundStyle(fill ? Color.surface : Color.brand).frame(minHeight: 35).padding(.horizontal, 20).background(fill ? Color.brand : Color.brandSoft).clipShape(Capsule()).overlay(alignment: .topTrailing) {
            if notif {
                Circle().fill(Color.success).stroke(Color.surface, style: StrokeStyle(lineWidth: 2, lineJoin: .miter)).frame(width: 10, height: 10)
            }
        }
    }
}
