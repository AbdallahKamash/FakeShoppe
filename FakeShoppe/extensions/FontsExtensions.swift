//
//  FontsExtensions.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

extension Font {
    static func nunitoSans(_ size: CGFloat) -> Font {
        .custom("Nunito Sans", size: size, relativeTo: textStyle(for: size))
    }
    
    static func raleway(_ size: CGFloat) -> Font {
        .custom("Raleway", size: size, relativeTo: textStyle(for: size))
    }
    
    static func poppinsMedium(_ size: CGFloat) -> Font {
        .custom("Poppins", size: size, relativeTo: textStyle(for: size))
    }

    /// The system text style whose Dynamic Type curve a custom size should follow,
    /// so large titles grow less than body text (as the system styles do).
    private static func textStyle(for size: CGFloat) -> Font.TextStyle {
        switch size {
        case 34...: return .largeTitle
        case 28..<34: return .title
        case 22..<28: return .title2
        case 20..<22: return .title3
        case 17..<20: return .body
        case 15..<17: return .subheadline
        case 13..<15: return .footnote
        case 12..<13: return .caption
        default: return .caption2
        }
    }
}
