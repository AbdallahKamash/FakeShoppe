//
//  BagIcon.swift
//  FakeShoppe
//

import SwiftUI

/// How full the Bag tab's icon looks. The badge has the exact number; this is the glance.
nonisolated enum BagLevel: Int, CaseIterable, Sendable {
    case empty, some, half, full

    init(count: Int) {
        self = switch count {
        case ...0: .empty
        case 1...2: .some
        case 3...5: .half
        default: .full
        }
    }

    /// How much of the bag's body is filled.
    var fraction: CGFloat {
        switch self {
        case .empty: 0
        case .some: 0.34
        case .half: 0.66
        case .full: 1
        }
    }
}

/// The Bag tab's icon: the system's own bag, filled from the bottom up. Drawn from the two
/// SF Symbols, so it matches the tabs beside it in weight and shape.
enum BagIcon {
    private static var drawn: [BagLevel: Image] = [:]

    static func image(count: Int) -> Image {
        let level = BagLevel(count: count)
        if let image = drawn[level] { return image }
        let image = Image(uiImage: draw(level))
        drawn[level] = image
        return image
    }

    static func draw(_ level: BagLevel) -> UIImage {
        let style = UIImage.SymbolConfiguration(pointSize: 20, weight: .medium, scale: .large)
        guard let outline = UIImage(systemName: "bag", withConfiguration: style),
              let filled = UIImage(systemName: "bag.fill", withConfiguration: style) else { return UIImage() }
        // The handle is the top quarter; only the body below it fills.
        let size = outline.size
        let body = size.height * 0.72
        return UIGraphicsImageRenderer(size: size).image { context in
            outline.draw(at: .zero)
            let top = size.height - body * level.fraction
            context.cgContext.clip(to: CGRect(x: 0, y: top, width: size.width, height: size.height - top))
            filled.draw(in: CGRect(origin: .zero, size: size))
        }
        .withRenderingMode(.alwaysTemplate)
    }
}
