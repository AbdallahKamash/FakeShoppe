//
//  ProductGallery.swift
//  FakeShoppe
//

import SwiftUI

/// A product's photos, one page each. A tap opens them full screen, where they zoom.
/// Products have one photo today; more in the catalog would simply add pages.
struct ProductGallery: View {
    let item: Item
    let photos: [URL]
    var cornerRadius: CGFloat = Radius.xl
    @State private var page: Int? = 0
    @State private var isFullScreen = false

    private var spokenLabel: String {
        String(localized: "Image \((page ?? 0) + 1) of \(max(photos.count, 1)), \(Catalog.details(of: item.id).imageAlt ?? item.name)")
    }

    var body: some View {
        VStack(spacing: Spacing.sm) {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(photos.isEmpty ? [nil] : photos.map(Optional.some), id: \.self) { photo in
                        RemoteImage(url: photo, fallbackSymbol: item.symbolName, maxPixels: nil)
                            .containerRelativeFrame(.horizontal)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $page)
            .scrollIndicators(.hidden)
            .scrollDisabled(photos.count < 2)
            .clipShape(RoundedRectangle(cornerRadius))
            .contentShape(Rectangle())
            .onTapGesture { if !photos.isEmpty { isFullScreen = true } }
            if photos.count > 1 { PageDots(count: photos.count, current: page ?? 0) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
        .accessibilityAddTraits(photos.isEmpty ? .isImage : [.isImage, .isButton])
        .accessibilityHint(photos.isEmpty ? "" : "Opens the photo full screen")
        .accessibilityAction { if !photos.isEmpty { isFullScreen = true } }
        .fullScreenCover(isPresented: $isFullScreen) {
            PhotoViewer(photos: photos, label: spokenLabel, start: page ?? 0)
        }
    }
}

/// Photos full screen: pinch or double-tap to zoom, swipe between them.
private struct PhotoViewer: View {
    let photos: [URL]
    let label: String
    @State private var page: Int
    @Environment(\.dismiss) private var dismiss

    init(photos: [URL], label: String, start: Int) {
        self.photos = photos
        self.label = label
        _page = State(initialValue: start)
    }

    var body: some View {
        NavigationStack {
            TabView(selection: $page) {
                ForEach(photos.indices, id: \.self) { index in
                    ZoomablePhoto(url: photos[index])
                        .ignoresSafeArea()
                        .accessibilityLabel(label)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: photos.count > 1 ? .automatic : .never))
            .ignoresSafeArea()
            .background(Color.black)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
    }
}

/// UIKit's scroll view, because it zooms around the fingers, rubber-bands and
/// decelerates the way Photos does.
private struct ZoomablePhoto: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> ZoomView { ZoomView(url: url) }
    func updateUIView(_ view: ZoomView, context: Context) {}

    final class ZoomView: UIScrollView, UIScrollViewDelegate {
        private let imageView = UIImageView()

        init(url: URL) {
            super.init(frame: .zero)
            delegate = self
            maximumZoomScale = 4
            showsVerticalScrollIndicator = false
            showsHorizontalScrollIndicator = false
            contentInsetAdjustmentBehavior = .never
            imageView.contentMode = .scaleAspectFit
            imageView.accessibilityIgnoresInvertColors = true
            isAccessibilityElement = true
            accessibilityTraits = .image
            addSubview(imageView)
            let doubleTap = UITapGestureRecognizer(target: self, action: #selector(toggleZoom))
            doubleTap.numberOfTapsRequired = 2
            addGestureRecognizer(doubleTap)
            Task { [weak self] in
                let image = try? await ImagePipeline.shared.image(for: url)
                self?.imageView.image = image
            }
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("Made in code only") }

        override func layoutSubviews() {
            super.layoutSubviews()
            guard zoomScale == 1, imageView.frame.size != bounds.size else { return }
            imageView.frame = CGRect(origin: .zero, size: bounds.size)
            contentSize = bounds.size
        }

        func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }

        @objc private func toggleZoom(_ gesture: UITapGestureRecognizer) {
            if zoomScale > 1 {
                setZoomScale(1, animated: true)
            } else {
                let point = gesture.location(in: imageView)
                let size = CGSize(width: bounds.width / 2.5, height: bounds.height / 2.5)
                zoom(to: CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height), animated: true)
            }
        }
    }
}
