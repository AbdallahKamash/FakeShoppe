//
//  Colors.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

extension Color {
    static var invertedPrimary: Color {
        Color(
            UIColor { traitCollection in
                return traitCollection.userInterfaceStyle == .dark
                ? .black : .white
            }
        )
    }
}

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
    static let bluePure     = Color(hex: "#0052ff")
    static let dmBluePure   = Color(hex: "#0012ff")
    static let blueIce      = Color(hex: "#dee8ff")
    static let dmBlueIce    = Color(hex: "#a3bfff")
    static let grayMedium   = Color(hex: "#cccfd4")
    static let dmGrayMedium = Color(hex: "#2f3237")
    static let grayLight    = Color(hex: "#f0f0f0")
    static let dmGrayLight  = Color(hex: "#181818")
    static let notif        = Color(hex: "#08C514")
    
    /// Medium gray: placeholders, unselected indicators, image placeholders.
    static var neutralStrong: Color {
        Color(
            UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                ? UIColor(Color.dmGrayMedium)
                : UIColor(Color.grayMedium)
            }
        )
    }
    
    /// Light gray: field borders, card shadows, subtle backgrounds.
    static var neutralSubtle: Color {
        Color(
            UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                ? UIColor(Color.dmGrayLight)
                : UIColor(Color.grayLight)
            }
        )
    }
    
    /// Main brand blue: primary buttons, icons, selected states.
    static var brandPrimary: Color {
        Color(
            UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                ? UIColor(Color.dmBlueIce)
                : UIColor(Color.bluePure)
            }
        )
    }
    
    /// Secondary brand blue: tinted backgrounds, secondary fills.
    static var brandSecondary: Color {
        Color(
            UIColor { traitCollection in
                traitCollection.userInterfaceStyle == .dark
                ? UIColor(Color.dmBluePure)
                : UIColor(Color.blueIce)
            }
        )
    }
}

// MARK: - Semantic colors
// Use these instead of raw .red/.green/.gray, so status colors stay consistent
// and can be retuned in one place. System colors already adapt to dark mode.
extension Color {
    static var statusSuccess: Color { Color(uiColor: .systemGreen) }
    static var statusError: Color { Color(uiColor: .systemRed) }
    static var statusInfo: Color { .brandPrimary }

    /// Fill for the discount badge on sale items.
    static var saleBadgeGradient: LinearGradient {
        LinearGradient(
            colors: [Color(uiColor: .systemRed), Color(uiColor: .systemPink).opacity(0.5)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Unselected page indicators.
    static var inactiveIndicator: Color { .neutralStrong }
}
