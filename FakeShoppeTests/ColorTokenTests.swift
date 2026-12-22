//
//  ColorTokenTests.swift
//  FakeShoppeTests
//

import Testing
import UIKit
@testable import FakeShoppe

@MainActor
@Suite("Colour tokens")
struct ColorTokenTests {
    /// Light, dark, and both with Increase Contrast.
    static let appearances: [UITraitCollection] = [
        UITraitCollection { $0.userInterfaceStyle = .light },
        UITraitCollection { $0.userInterfaceStyle = .dark },
        UITraitCollection { $0.userInterfaceStyle = .light; $0.accessibilityContrast = .high },
        UITraitCollection { $0.userInterfaceStyle = .dark; $0.accessibilityContrast = .high },
    ]

    /// Text/background pairs that must meet WCAG AA for normal text (4.5:1).
    nonisolated static let textPairs: [(text: ColorToken, background: ColorToken)] = [
        (.textPrimary, .ground), (.textPrimary, .surface),
        (.textSecondary, .ground), (.textSecondary, .surface),
        (.brand, .ground), (.brand, .surface),
        (.onBrand, .brandBand), (.onBrandSecondary, .brandBand),
        (.onBrandTint, .brand),
        (.ink, .sticker),
        (.success, .surface), (.warning, .surface), (.danger, .surface),
    ]

    @Test("Every token exists in the asset catalog", arguments: ColorToken.allCases)
    func tokenExists(_ token: ColorToken) {
        #expect(UIColor(named: token.rawValue, in: .main, compatibleWith: nil) != nil)
    }

    @Test("Text pairs meet 4.5:1 in every appearance", arguments: textPairs.indices)
    func contrast(_ index: Int) throws {
        let pair = Self.textPairs[index]
        for traits in Self.appearances {
            let text = try #require(UIColor(named: pair.text.rawValue, in: .main, compatibleWith: traits))
            let background = try #require(UIColor(named: pair.background.rawValue, in: .main, compatibleWith: traits))
            let ratio = Self.contrastRatio(text.resolvedColor(with: traits), background.resolvedColor(with: traits))
            #expect(ratio >= 4.5, "\(pair.text) on \(pair.background) is \(ratio):1 (style \(traits.userInterfaceStyle.rawValue), contrast \(traits.accessibilityContrast.rawValue))")
        }
    }

    /// Outlines say where to type, so WCAG 1.4.11 asks for 3:1.
    @Test("Field outlines meet 3:1 in every appearance", arguments: [ColorToken.ground, .surface])
    func fieldOutline(_ background: ColorToken) throws {
        for traits in Self.appearances {
            let outline = try #require(UIColor(named: ColorToken.fieldOutline.rawValue, in: .main, compatibleWith: traits))
            let behind = try #require(UIColor(named: background.rawValue, in: .main, compatibleWith: traits))
            let ratio = Self.contrastRatio(outline.resolvedColor(with: traits), behind.resolvedColor(with: traits))
            #expect(ratio >= 3, "\(background): \(ratio):1 (style \(traits.userInterfaceStyle.rawValue), contrast \(traits.accessibilityContrast.rawValue))")
        }
    }

    static func contrastRatio(_ a: UIColor, _ b: UIColor) -> Double {
        let la = luminance(a), lb = luminance(b)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    static func luminance(_ color: UIColor) -> Double {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, alpha: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &alpha)
        func channel(_ c: CGFloat) -> Double {
            let c = Double(c)
            return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
    }
}
