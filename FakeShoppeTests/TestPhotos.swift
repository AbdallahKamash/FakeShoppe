//
//  TestPhotos.swift
//  FakeShoppeTests
//

import UIKit

/// Real images for photo tests, drawn in memory.
enum TestPhotos {
    static func image(width: CGFloat, height: CGFloat) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
            UIColor.systemTeal.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
    }

    static func jpeg(width: CGFloat = 64, height: CGFloat = 64) -> Data {
        image(width: width, height: height).jpegData(compressionQuality: 0.8)!
    }
}
