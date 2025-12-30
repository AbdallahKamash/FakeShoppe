//
//  FlashSaleGird.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 11/12/2025.
//

import SwiftUI

struct FlashSaleGird: View {
    var body: some View {
        VStack {
            let items = Array(45..<59)
            let rows = Int(ceil(Double(items.count) / 3.0))
            
            ForEach(0..<rows, id: \.self) { row in
                HStack {
                    ForEach(0..<3, id: \.self) { col in
                        let index = row * 3 + col
                        if index < items.count {
                            RoundedRectangle(cornerRadius: 9)
                                .frame(height: 114)
                                .foregroundStyle(Color.invertedPrimary)
                                .shadow(color: Color.asg, radius: 10)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 6)
                                        .padding(5)
                                        .foregroundStyle(Color.asg)
                                        .overlay(alignment: .topTrailing) {
                                            Text("20%")
                                                .font(.raleway(13).bold())
                                                .foregroundStyle(Color.invertedPrimary)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 2)
                                                .background(LinearGradient(colors: [.red, .pink.opacity(0.5)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                                .clipShape(UnevenRoundedRectangle(cornerRadii: RectangleCornerRadii(topLeading: 0, bottomLeading: 6, bottomTrailing: 0, topTrailing: 6)))
                                                .padding(5)
                                        }
                                }
                                .overlay {
                                    Text(fakeItems["item\(items[index] + 1)"]?.name ?? "").padding(10)
                                }
                        } else {
                            RoundedRectangle(cornerRadius: 9)
                                .frame(height: 114)
                                .opacity(0)
                        }
                    }
                }
            }
        }.padding(.horizontal)
    }
}


#Preview {
    FlashSaleGird()
}
