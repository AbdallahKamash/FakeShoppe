//
//  Avatar.swift
//  FakeShoppe
//

import SwiftUI

/// The user's photo, or their initials until there is one. The photo is loaded once by
/// `ProfileStore`, so nothing flickers when the tab opens.
struct Avatar: View {
    var size: CGFloat = 40
    @Environment(ProfileStore.self) private var profiles
    @ScaledMetric private var textScale = 1.0

    nonisolated static func initials(of name: String) -> String {
        let words = name.split(whereSeparator: \.isWhitespace)
        return [words.first, words.count > 1 ? words.last : nil].compactMap { $0?.first }.map { $0.uppercased() }.joined()
    }

    var body: some View {
        Group {
            if let image = profiles.image {
                Image(uiImage: image).resizable().scaledToFill().accessibilityIgnoresInvertColors()
            } else {
                let initials = Self.initials(of: profiles.profile.name)
                Group {
                    if initials.isEmpty { Image(systemName: "person.fill") } else { Text(initials) }
                }
                .font(.system(size: size * min(0.4 * textScale, 0.55), weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(Color.brand)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.brandSoft)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}
