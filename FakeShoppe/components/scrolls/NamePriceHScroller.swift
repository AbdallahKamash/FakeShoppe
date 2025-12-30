//
//  NamePriceHScroller.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 11/12/2025.
//

import SwiftUI

struct NamePriceHScroller: View {
    var range: Range<Int> = 0..<12
    var initV: Int = 0
    var body: some View {
        ScrollView(.horizontal) {
            HStack {
                Spacer()
                Spacer()
                ForEach(range, id: \.self) { i in
                    VStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 9).foregroundStyle(Color.invertedPrimary).shadow(color: Color.asg, radius: 6).frame(height: 140).overlay {
                            AsyncImage(url: URL(string: "https://placehold.co/130x130.png")) { phase in
                                        switch phase {
                                        case .empty:
                                            ProgressView()
                                        case .success(let image):
                                            image
                                                .resizable()
                                                .aspectRatio(contentMode: .fill)
                                                .frame(width: 130, height: 130)
                                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                        case .failure:
                                            Image(systemName: "photo.stack")
                                                .foregroundColor(.red)
                                        @unknown default:
                                            EmptyView()
                                        }
                            }.padding(5)
                        }
                        Text(fakeItems["item\(i+1)"]!.name)
                            .font(.nunitoSans(12))
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack {
                            Text("$"+fakeItems["item\(i+1)"]!.price.description).font(.raleway(17).bold())
                            Spacer()
                        }
                    }.frame(width: 140)
                }
                Spacer()
                Spacer()
            }.padding(.vertical)
        }.scrollIndicators(.hidden)
    }
}

#Preview {
    NamePriceHScroller()
}
