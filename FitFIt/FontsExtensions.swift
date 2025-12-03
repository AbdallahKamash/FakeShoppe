//
//  FontsExtensions.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

extension Font {
    
    // MARK: - Nunito Sans (Variable Font)
    static func nunitoSans(_ size: CGFloat) -> Font {
        .custom("Nunito Sans", size: size)
    }
    
    // MARK: - Raleway (Variable Font)
    static func raleway(_ size: CGFloat) -> Font {
        .custom("Raleway", size: size)
    }

    // MARK: - Poppins (Static Font)
    static func poppinsMedium(_ size: CGFloat) -> Font {
        .custom("Poppins", size: size)
    }
}
