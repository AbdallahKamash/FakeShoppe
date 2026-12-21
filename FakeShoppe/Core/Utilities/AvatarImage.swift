//
//  AvatarImage.swift
//  FakeShoppe
//

import UIKit

/// Turns a picked photo into what the `avatars` bucket stores.
nonisolated enum AvatarImage {
    /// The longest side, in pixels. Avatars show at most about 120 pt (360 px at 3x).
    static let maxPixels: CGFloat = 512
    static let quality: CGFloat = 0.8

    /// `image` scaled down to fit `maxPixels` (never up), as JPEG.
    static func jpegData(from image: UIImage?) -> Data? {
        guard let image, image.size.width > 0, image.size.height > 0 else { return nil }
        let pixelSize = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        let factor = min(1, maxPixels / max(pixelSize.width, pixelSize.height))
        let target = CGSize(width: (pixelSize.width * factor).rounded(), height: (pixelSize.height * factor).rounded())

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let resized = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: quality)
    }
}
