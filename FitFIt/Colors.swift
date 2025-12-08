//
//  Colors.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        _ = scanner.scanString("#")
        
        var rgb: UInt64 = 0
        scanner.scanHexInt64(&rgb)
        
        let r = Double((rgb >> 16) & 0xFF) / 255
        let g = Double((rgb >> 8) & 0xFF) / 255
        let b = Double(rgb & 0xFF) / 255
        
        self.init(red: r, green: g, blue: b)
    }
}

extension Color {
    static let bluePure          = Color(hex: "#0052ff")
    static let blueIce           = Color(hex: "#dee8ff")
    static let grayMedium3       = Color(hex: "#cccfd4")
    static let grayLight6        = Color(hex: "#f0f0f0")
}

