//
//  SizeGuide.swift
//  FakeShoppe
//

import Foundation

/// Body measurements for each size, by category. Made up from common European charts, like
/// the products; kept in centimetres and shown in the shopper's unit.
nonisolated struct SizeGuide: Hashable, Sendable {
    struct Row: Hashable, Sendable, Identifiable {
        let size: String
        /// Centimetres, one range for each of the guide's measurements.
        let ranges: [ClosedRange<Double>]
        var id: String { size }
    }

    let measurements: [String]
    /// How to take the measurement.
    let advice: String
    let rows: [Row]

    /// The guide for a product, with only the sizes it comes in; nil when its size needs no guide.
    init?(category: String, sizes: [String]) {
        let table: [(String, [ClosedRange<Double>])]
        switch category {
        case "Shirts", "Hoodies":
            measurements = [String(localized: "Chest"), String(localized: "Waist")]
            advice = String(localized: "Measure around the fullest part of your chest, with the tape level and your arms down. Between two sizes, take the larger one for a loose fit.")
            table = [("XS", [82...87, 70...75]), ("S", [88...93, 76...81]), ("M", [94...101, 82...89]),
                     ("L", [102...109, 90...97]), ("XL", [110...117, 98...105]), ("XXL", [118...127, 106...115])]
        case "Pants":
            measurements = [String(localized: "Waist"), String(localized: "Hips")]
            advice = String(localized: "Measure around your waist where you wear your trousers, without pulling the tape tight.")
            table = [("XS", [70...75, 84...89]), ("S", [76...81, 90...95]), ("M", [82...89, 96...102]),
                     ("L", [90...97, 103...109]), ("XL", [98...105, 110...116]),
                     ("28", [71...73, 86...88]), ("30", [76...78, 91...93]), ("32", [81...83, 96...98]),
                     ("34", [86...88, 101...103]), ("36", [91...93, 106...108]), ("38", [96...98, 111...113])]
        case "Shoes":
            measurements = [String(localized: "Foot length")]
            advice = String(localized: "Stand on a sheet of paper, mark your heel and longest toe, and measure between them. Do it in the evening: feet are a little larger then.")
            table = (39...46).map { size in
                // A European size is one and a half times the shoe's inner length.
                let inner = Double(size) / 1.5
                let foot: ClosedRange<Double> = (inner - 1.6)...(inner - 1.05)
                return (String(size), [foot])
            }
        case "Hats":
            measurements = [String(localized: "Head")]
            advice = String(localized: "Measure around your head, just above your ears and eyebrows.")
            table = [("S/M", [54...57]), ("L/XL", [58...61])]
        default:
            return nil
        }
        let offered = table.filter { sizes.contains($0.0) }
        guard offered.count > 1 else { return nil }
        rows = offered.map { Row(size: $0.0, ranges: $0.1) }
    }

    /// "94–101" in centimetres, "37–39.8" in inches: as many decimals as it takes to keep sizes apart.
    static func text(_ range: ClosedRange<Double>, inInches: Bool, locale: Locale = .current) -> String {
        let factor = inInches ? 1 / 2.54 : 1
        let isNarrow = range.upperBound - range.lowerBound < 3
        let style = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0...((isNarrow ? 1 : 0) + (inInches ? 1 : 0)))).locale(locale)
        return "\((range.lowerBound * factor).formatted(style))–\((range.upperBound * factor).formatted(style))"
    }
}
