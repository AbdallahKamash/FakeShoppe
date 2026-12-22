//
//  ProductShareLink.swift
//  FakeShoppe
//

import SwiftUI

/// The product page's Share button. Shares the product's link with a preview
/// showing the product name and photo.
///
/// The link is a plain `URL`, which is already `Transferable`, so no custom
/// share type is needed. Messages won't draw a rich link card for a custom
/// scheme; that needs the https links from plan step 6.5.
struct ProductShareLink: View {
    let item: Item

    /// Starts as the category symbol so the button works straight away; the
    /// photo replaces it once loaded, without holding up the page.
    @State private var previewImage: Image

    init(item: Item) {
        self.item = item
        _previewImage = State(initialValue: Self.symbolImage(for: item))
    }

    var body: some View {
        if let url = ProductLink.url(for: item) {
            // The default label is the system share icon with the title "Share",
            // which VoiceOver reads as "Share".
            ShareLink(
                item: url,
                subject: Text(item.name),
                // The link opens only where the app is installed, so say what it is.
                message: Text("\(item.name) at FakeShoppe"),
                preview: SharePreview(item.name, image: previewImage)
            )
            .task(id: item.imageUrl) { await loadPhoto() }
        }
    }

    private func loadPhoto() async {
        guard let url = item.imageUrl,
              let photo = try? await ImagePipeline.shared.image(for: url) else { return }
        previewImage = Image(uiImage: photo)
    }

    /// The category symbol drawn as a bitmap: a bare `Image(systemName:)` can
    /// come out tiny or blank in the share sheet's header.
    private static func symbolImage(for item: Item) -> Image {
        let config = UIImage.SymbolConfiguration(pointSize: 120, weight: .regular)
        if let symbol = UIImage(systemName: item.symbolName, withConfiguration: config)?
            .withTintColor(UIColor(Color.brand), renderingMode: .alwaysOriginal) {
            return Image(uiImage: symbol)
        }
        return Image(systemName: item.symbolName)
    }
}

#Preview {
    NavigationStack {
        Text("Product")
            .toolbar { ProductShareLink(item: Catalog.all[0]) }
    }
}
