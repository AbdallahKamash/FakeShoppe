//
//  Ticket.swift
//  FakeShoppe
//

import SwiftUI

/// A coupon: a rounded card with a bite out of each side, `notchY` from the bottom.
nonisolated struct Ticket: Shape {
    var cornerRadius: CGFloat = Radius.xl
    var notchRadius: CGFloat = 10
    let notchY: CGFloat

    func path(in rect: CGRect) -> Path {
        let y = rect.maxY - notchY
        let card = Path(roundedRect: rect, cornerRadius: cornerRadius, style: .continuous)
        return [rect.minX, rect.maxX].reduce(card) { shape, x in
            shape.subtracting(Path(ellipseIn: CGRect(x: x - notchRadius, y: y - notchRadius, width: notchRadius * 2, height: notchRadius * 2)))
        }
    }
}
