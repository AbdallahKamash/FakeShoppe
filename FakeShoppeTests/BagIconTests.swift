//
//  BagIconTests.swift
//  FakeShoppeTests
//

import Testing
import UIKit
@testable import FakeShoppe

@Suite("Bag icon") struct BagIconTests {
    @Test("It fills in four steps", arguments: [(0, BagLevel.empty), (1, .some), (2, .some), (3, .half), (5, .half), (6, .full), (99, .full)])
    func levels(count: Int, level: BagLevel) {
        #expect(BagLevel(count: count) == level)
    }

    @Test("Each step shows more ink than the one before, at the same size")
    @MainActor
    func ink() {
        let images = BagLevel.allCases.map(BagIcon.draw)
        let inks = images.map(ink)
        #expect(zip(inks, inks.dropFirst()).allSatisfy { $0 < $1 }, "\(inks)")
        #expect(Set(images.map(\.size.height)).count == 1)
        #expect(images.allSatisfy { $0.renderingMode == .alwaysTemplate })
    }

    /// The sum of the picture's opacity.
    private func ink(_ image: UIImage) -> Int {
        guard let picture = image.cgImage else { return 0 }
        var pixels = [UInt8](repeating: 0, count: picture.width * picture.height)
        let context = CGContext(data: &pixels, width: picture.width, height: picture.height, bitsPerComponent: 8,
                                bytesPerRow: picture.width, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue)
        context?.draw(picture, in: CGRect(x: 0, y: 0, width: picture.width, height: picture.height))
        return pixels.reduce(0) { $0 + Int($1) }
    }
}
