//
//  Metrics.swift
//  FakeShoppe
//

import SwiftUI

extension RoundedRectangle {
    /// A continuous-corner rounded rectangle with a design-system radius.
    init(_ radius: CGFloat) {
        self.init(cornerRadius: radius, style: .continuous)
    }
}
