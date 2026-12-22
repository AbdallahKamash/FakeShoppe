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
    @State private var loadedURL: URL?
    @Environment(\.isOnline) private var isOnline
    @Environment(\.loadsPhotos) private var loadsPhotos

    /// What to draw now. A large photo starts as the card's copy, so opening a product
    /// never flashes the symbol.
    private var image: UIImage? {
        if case .loaded(let image) = phase { return image }
        guard let url, loadsPhotos else { return nil }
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
            // Smart Invert leaves photos as they are.
            .accessibilityIgnoresInvertColors()
            .animation(Motion.standard, value: phase)
            // Again when the connection comes back, for photos that failed without it.
            .task(id: Attempt(url: url, isOnline: isOnline)) { await load() }
    }

    private struct Attempt: Hashable {
        let url: URL?
        let isOnline: Bool
    }

    private func load() async {
        if url != nil, loadedURL == url { return }
        guard let url, loadsPhotos else {
            phase = .failed
            return
        }
        do {
            phase = .loaded(try await ImagePipeline.shared.image(for: url, maxPixels: maxPixels))
            loadedURL = url
        } catch {
            if !Task.isCancelled { phase = .failed }
        }
    }
}

extension EnvironmentValues {
    /// Off in snapshot tests, which must look the same without a network.
    @Entry var loadsPhotos = true
    /// Whether the phone has a connection, so that views can try again when it returns.
    @Entry var isOnline = true
}
