//
//  CountryFlag.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

struct CountryFlag: View {
    let code: String
    var body: some View {
        Image(code).resizable().frame(width: 24, height: 18).clipShape(RoundedRectangle(cornerRadius: 4))
    }
}

#Preview {
    CountryFlag(code: "us")
}
