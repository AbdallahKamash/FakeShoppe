//
//  RemoteImage.swift
//  FakeShoppe
//

import SwiftUI

/// A cached remote image on a `surfaceSunken` well (see DESIGN.md → Components).
///
/// While loading, and when there is no URL or the download fails, it shows
/// `fallbackSymbol`. It fills whatever frame it is given, so callers fix the
/// aspect ratio and the layout never shifts when the photo arrives.
struct RemoteImage: View {
    let url: URL?
    var fallbackSymbol = "photo"
    /// The longest side to decode, in pixels: enough for a card by default. nil for a
    /// photo that fills the screen.
    var maxPixels: Int? = Self.cardPixels

    static let cardPixels = 640

    private enum Phase: Equatable {
        case loading, loaded(UIImage), failed
    }

    @State private var phase = Phase.loading

    /// What to draw now. A large photo starts as the card's copy, so opening a product
    /// never flashes the symbol.
    private var image: UIImage? {
        if case .loaded(let image) = phase { return image }
        guard let url else { return nil }
        return ImagePipeline.shared.cached(url, maxPixels: maxPixels)
            ?? ImagePipeline.shared.cached(url, maxPixels: Self.cardPixels)
    }

    var body: some View {
        Color.surfaceSunken
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                } else {
                    Image(systemName: fallbackSymbol)
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(Color.brand.opacity(phase == .loading ? 0.35 : 1))
                        .scaleEffect(0.5)
                }
            }
            .clipped()
            .animation(Motion.standard, value: phase)
            .task(id: url) { await load() }
    }

    private func load() async {
        guard let url else {
            phase = .failed
            return
        }
        do {
            phase = .loaded(try await ImagePipeline.shared.image(for: url, maxPixels: maxPixels))
        } catch {
            if !Task.isCancelled { phase = .failed }
        }
    }
}
