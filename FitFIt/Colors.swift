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
    
    // MARK: - Blues
    static let bluePrimary       = Color(hex: "#004dff")
    static let blueBright        = Color(hex: "#0042e0")
    static let blueVivid         = Color(hex: "#004aff")
    static let blueDeep          = Color(hex: "#003be3")
    static let bluePure          = Color(hex: "#0052ff")
    static let blueRoyal         = Color(hex: "#2961ed")
    static let blueSkySoft       = Color(hex: "#9eb5e8")
    static let blueSkyLight      = Color(hex: "#c7d6fa")
    static let blueSkyPale       = Color(hex: "#d9e3ff")
    static let blueIce           = Color(hex: "#dee8ff")
    static let blueFrost         = Color(hex: "#f2f5ff")
    static let blueMist          = Color(hex: "#f7faff")
    static let blueExtraLight    = Color(hex: "#fcfcff")
    static let blueAccent        = Color(hex: "#4070f0")
    static let blueIndigoLight   = Color(hex: "#ccd9fa")
    static let blueSoftTint      = Color(hex: "#8cc7ff")
    static let blueBlended       = Color(hex: "#5982d9")
    static let blueSteel         = Color(hex: "#bfc7e6")
    static let blueLavenderLight = Color(hex: "#abbff7")
    static let blueLavenderSoft  = Color(hex: "#8aadff")
    static let blueBold          = Color(hex: "#0d54ff")
    static let blueUltraDeep     = Color(hex: "#0d29ba")
    static let blueRoyalBright   = Color(hex: "#3873ff")

    // MARK: - Grays
    static let grayDark1         = Color(hex: "#212121")
    static let grayDark2         = Color(hex: "#1f1f1f")
    static let grayDark3         = Color(hex: "#141414")
    static let grayDark4         = Color(hex: "#1c1c1c")
    static let grayDark5         = Color(hex: "#292929")
    static let grayDark6         = Color(hex: "#0d0d0d")
    static let grayDark7         = Color(hex: "#0a0a0a")
    static let grayMedium1       = Color(hex: "#4f545c")
    static let grayMedium2       = Color(hex: "#adb3bd")
    static let grayMedium3       = Color(hex: "#cccfd4")
    static let grayMedium4       = Color(hex: "#c4c4c4")
    static let grayMedium5       = Color(hex: "#d1d1d1")
    static let grayMedium6       = Color(hex: "#b5a3a3")
    static let grayLight1        = Color(hex: "#e8e8eb")
    static let grayLight2        = Color(hex: "#e8e8e8")
    static let grayLight3        = Color(hex: "#ededed")
    static let grayLight4        = Color(hex: "#ebebeb")
    static let grayLight5        = Color(hex: "#d9d9d9")
    static let grayLight6        = Color(hex: "#f0f0f0")
    static let grayCoolLight     = Color(hex: "#ccd4eb")
    static let graySoftWhite     = Color(hex: "#f5f5ff")
    static let grayNeutral       = Color(hex: "#c7c7c7")

    // MARK: - Reds
    static let redSoft           = Color(hex: "#ffebeb")
    static let redLight1         = Color(hex: "#f2adad")
    static let redLight2         = Color(hex: "#f7cfcf")
    static let redLight3         = Color(hex: "#f2b8b8")
    static let redMid1           = Color(hex: "#d97373")
    static let redMid2           = Color(hex: "#ed4f4f")
    static let redStrong1        = Color(hex: "#f53d3d")
    static let redStrong2        = Color(hex: "#f54f4f")
    static let redStrong3        = Color(hex: "#ff3333")
    static let redVibrant        = Color(hex: "#eb001c")
    static let redPinkish        = Color(hex: "#f24d75")
    static let redHotPink        = Color(hex: "#ff578f")

    // MARK: - Oranges / Yellows
    static let orangeSoft        = Color(hex: "#ff8000")
    static let orangeStrong      = Color(hex: "#ff5e00")
    static let yellowWarm1       = Color(hex: "#eda61c")
    static let yellowWarm2       = Color(hex: "#e3a61a")
    static let yellowWarm3       = Color(hex: "#f2bd14")
    static let yellowWarm4       = Color(hex: "#ffdf70")
    static let yellowBright1     = Color(hex: "#f79e1c")
    static let yellowBright2     = Color(hex: "#f2b01c")
    static let yellowBright3     = Color(hex: "#ebbd33")
    static let yellowLight       = Color(hex: "#ffd470")

    // MARK: - Greens
    static let greenNeon         = Color(hex: "#08c414")
    static let greenLime         = Color(hex: "#9eeb45")

    // MARK: - Misc Colors
    static let pinkLavender      = Color(hex: "#9e3dba")
    static let tealBright        = Color(hex: "#0da8ba")

    // MARK: - Complementary Blues → Oranges / Warm
    static let dmBluePrimary       = Color(hex: "#ffb200")
    static let dmBlueBright        = Color(hex: "#ffbd00")
    static let dmBlueVivid         = Color(hex: "#ffb600")
    static let dmBlueDeep          = Color(hex: "#ffc200")
    static let dmBluePure          = Color(hex: "#ffa700")
    static let dmBlueRoyal         = Color(hex: "#f5aa1c")
    static let dmBlueSkySoft       = Color(hex: "#e8c39e")
    static let dmBlueSkyLight      = Color(hex: "#f7d5c7")
    static let dmBlueSkyPale       = Color(hex: "#ffe0d9")
    static let dmBlueIce           = Color(hex: "#ffe9de")
    static let dmBlueFrost         = Color(hex: "#fff3f2")
    static let dmBlueMist          = Color(hex: "#fff9f7")
    static let dmBlueExtraLight    = Color(hex: "#fffafc")
    static let dmBlueAccent        = Color(hex: "#f0c040")
    static let dmBlueIndigoLight   = Color(hex: "#fae1cc")
    static let dmBlueSoftTint      = Color(hex: "#ffdf8c")
    static let dmBlueBlended       = Color(hex: "#d9a859")
    static let dmBlueSteel         = Color(hex: "#e6d0bf")
    static let dmBlueLavenderLight = Color(hex: "#f7dfab")
    static let dmBlueLavenderSoft  = Color(hex: "#ffd58a")
    static let dmBlueBold          = Color(hex: "#ffad0d")
    static let dmBlueUltraDeep     = Color(hex: "#ba5b0d")
    static let dmBlueRoyalBright   = Color(hex: "#ffb438")

    // MARK: - Grays (dark-mode tuned, not complementary)
    static let dmGrayDark1         = Color(hex: "#e5e5e5")
    static let dmGrayDark2         = Color(hex: "#e0e0e0")
    static let dmGrayDark3         = Color(hex: "#d6d6d6")
    static let dmGrayDark4         = Color(hex: "#d0d0d0")
    static let dmGrayDark5         = Color(hex: "#c4c4c4")
    static let dmGrayDark6         = Color(hex: "#bdbdbd")
    static let dmGrayDark7         = Color(hex: "#b8b8b8")

    static let dmGrayMedium1       = Color(hex: "#b6bcc4")
    static let dmGrayMedium2       = Color(hex: "#4a5058")
    static let dmGrayMedium3       = Color(hex: "#32363a")
    static let dmGrayMedium4       = Color(hex: "#3c3c3c")
    static let dmGrayMedium5       = Color(hex: "#606060")
    static let dmGrayMedium6       = Color(hex: "#4a3e3e")

    static let dmGrayLight1        = Color(hex: "#2a2a2c")
    static let dmGrayLight2        = Color(hex: "#2c2c2c")
    static let dmGrayLight3        = Color(hex: "#333333")
    static let dmGrayLight4        = Color(hex: "#2f2f2f")
    static let dmGrayLight5        = Color(hex: "#3a3a3a")
    static let dmGrayLight6        = Color(hex: "#363636")
    static let dmGrayCoolLight     = Color(hex: "#313742")
    static let dmGraySoftWhite     = Color(hex: "#303038")
    static let dmGrayNeutral       = Color(hex: "#3a3a3a")

    // MARK: - Reds → Cyans / Blues
    static let dmRedSoft           = Color(hex: "#e6ffff")
    static let dmRedLight1         = Color(hex: "#adf2f2")
    static let dmRedLight2         = Color(hex: "#cff7f7")
    static let dmRedLight3         = Color(hex: "#b8f2f2")
    static let dmRedMid1           = Color(hex: "#73d9d9")
    static let dmRedMid2           = Color(hex: "#4feded")
    static let dmRedStrong1        = Color(hex: "#3df5f5")
    static let dmRedStrong2        = Color(hex: "#4ff5f5")
    static let dmRedStrong3        = Color(hex: "#33ffff")
    static let dmRedVibrant        = Color(hex: "#00ebc4")
    static let dmRedPinkish        = Color(hex: "#4df2d1")
    static let dmRedHotPink        = Color(hex: "#57ffd4")

    // MARK: - Oranges / Yellows → Blues
    static let dmOrangeSoft        = Color(hex: "#0055ff")
    static let dmOrangeStrong      = Color(hex: "#0065ff")
    static let dmYellowWarm1       = Color(hex: "#1c6ced")
    static let dmYellowWarm2       = Color(hex: "#1a65e3")
    static let dmYellowWarm3       = Color(hex: "#146cf2")
    static let dmYellowWarm4       = Color(hex: "#70aaff")
    static let dmYellowBright1     = Color(hex: "#1c6ff7")
    static let dmYellowBright2     = Color(hex: "#1c72f2")
    static let dmYellowBright3     = Color(hex: "#3382eb")
    static let dmYellowLight       = Color(hex: "#70a6ff")

    // MARK: - Greens → Magentas / Purples
    static let dmGreenNeon         = Color(hex: "#c408ba")
    static let dmGreenLime         = Color(hex: "#eb45c1")

    // MARK: - Misc
    static let dmPinkLavender      = Color(hex: "#3dba9e")  // purple → green-cyan
    static let dmTealBright        = Color(hex: "#ba0d2d")  // teal → warm red
}

