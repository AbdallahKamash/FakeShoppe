//
//  ProductDetailView.swift
//  FakeShoppe
//

import SwiftUI

/// A product page: photos, price, size and colour, details, reviews and related products,
/// with the price and "Add to Bag" always in reach.
struct ProductDetailView: View {
    let item: Item

    @Environment(\.toast) private var toast
    @Environment(ShopStore.self) private var shop
    @Environment(ShopServices.self) private var services
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var model: ProductModel
    /// Bumped on each add, to trigger the success haptic.
    @State private var addCount = 0
    @State private var confirmedAdds = 0
    @State private var heartTaps = 0
    /// Bumped when "Add to Bag" is tapped without a size, to point at the picker.
    @State private var nudge = 0
    /// The width the page is given (not the device's), which picks the layout.
    @State private var width: CGFloat = 0
    @State private var visibleHeight: CGFloat = .infinity
    /// Whether the name has scrolled up out of sight, so the bar takes over showing it.
    @State private var showsTitle = false
    /// Briefly true after an add, while the button says so.
    @State private var justAdded = false
    @AccessibilityFocusState private var isPickerFocused: Bool

    init(item: Item) {
        self.item = item
        _model = State(initialValue: ProductModel(item: item))
    }

    private var isWishlisted: Bool { shop.isWishlisted(item.id) }
    private var quantityInBag: Int { shop.quantity(of: item.id) }
    private var sideBySide: Bool { ProductDetailLayout.isSideBySide(width: width) }
    private static let pickerID = "picker"

    /// Whether one more of the chosen variant can go in the bag.
    private var canAddMore: Bool {
        guard let variant = model.selection.variant else { return true }
        let limit = min(ShopStore.maxQuantity, model.selection.chosenStock ?? ShopStore.maxQuantity)
        return shop.quantity(of: item.id, variant: variant) < limit
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                if !sideBySide { heroPhoto }
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    if sideBySide {
                        // Wide space (iPad, landscape iPhone): picture beside the details, so
                        // neither the picture nor the text stretches across the whole screen.
                        HStack(alignment: .top, spacing: Spacing.xl) {
                            picture
                                .frame(maxHeight: max(160, visibleHeight - 32))
                            VStack(alignment: .leading, spacing: Spacing.lg) {
                                details
                                actions(proxy)
                            }
                        }
                    } else {
                        details
                    }
                    if let reviews = model.reviews.value {
                        ReviewsSection(productID: item.id, reviews: reviews)
                    } else {
                        ProgressView().frame(maxWidth: .infinity, minHeight: 120)
                    }
                }
                .padding(Spacing.lg)
                .frame(maxWidth: ProductDetailLayout.maxContentWidth)
                .frame(maxWidth: .infinity)
                // On a phone the details are a sheet drawn up over the photo.
                .background(Color.ground, in: UnevenRoundedRectangle(topLeadingRadius: Radius.band, topTrailingRadius: Radius.band))
                .padding(.top, sideBySide ? 0 : -(Radius.band + Spacing.lg))

                SectionHeader(title: String(localized: "You May Also Like"))
                ProductScroller(id: "related-\(item.id)", items: Catalog.related(to: item))
                    .padding(.bottom, Spacing.xl)
            }
            // The photo runs up behind the status bar and the glass buttons.
            .ignoresSafeArea(.container, edges: sideBySide ? [] : .top)
            // No bar behind the buttons until the name moves up into it.
            .scrollEdgeEffectHidden(!showsTitle && !sideBySide, for: .top)
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y > $0.containerSize.width } action: { _, isPast in
                withMotion(.quick) { showsTitle = isPast }
            }
            .safeAreaInset(edge: .bottom) {
                // Side by side, the button sits under the details instead: a bar across a
                // landscape iPhone would leave the picture almost no height.
                if !sideBySide {
                    actions(proxy)
                        .padding(.horizontal, Spacing.lg)
                        .padding(.vertical, Spacing.sm)
                        .frame(maxWidth: .infinity)
                        .background(.bar)
                }
            }
        }
        .onGeometryChange(for: CGSize.self) { proxy in
            // Width picks the layout; the height left between the bars caps the
            // picture side by side, so the photo fits a landscape iPhone.
            CGSize(width: proxy.size.width,
                   height: proxy.size.height - proxy.safeAreaInsets.top - proxy.safeAreaInsets.bottom)
        } action: { size in
            width = size.width
            visibleHeight = size.height
        }
        .scrollIndicators(.hidden)
        .background(Color.ground)
        .toolbarBackgroundVisibility(showsTitle || sideBySide ? .automatic : .hidden, for: .navigationBar)
        // Over the photo the buttons are dark on light glass, in dark mode too.
        .toolbarColorScheme(showsTitle || sideBySide ? nil : .light, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(item.name)
                    .font(.headline)
                    .lineLimit(1)
                    .opacity(showsTitle || sideBySide ? 1 : 0)
                    .accessibilityHidden(!showsTitle && !sideBySide)
            }
            ToolbarItem(placement: .topBarTrailing) {
                ProductShareLink(item: item)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    heartTaps += 1
                    shop.toggleWishlist(item.id)
                } label: {
                    Image(systemName: isWishlisted ? "heart.fill" : "heart")
                        .foregroundStyle(isWishlisted ? Color.brand : Color.primary)
                        .contentTransition(.symbolEffect(.replace))
                        .symbolEffect(.bounce, options: reduceMotion ? .speed(100) : .default, value: heartTaps)
                }
                .accessibilityLabel(isWishlisted ? "Remove from wishlist" : "Add to wishlist")
            }
        }
        // Named for VoiceOver and the back button's history menu; shown small.
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: addCount)
        .sensoryFeedback(.error, trigger: nudge)
        .sensoryFeedback(.selection, trigger: heartTaps)
        .onAppear { shop.markViewed(item.id) }
        .userActivity(ShopUserActivity.viewProduct) { activity in
            ShopUserActivity.fill(activity, title: item.name, link: ShopLink.product(item.id), isPublicProduct: true)
        }
        .task { await model.load(from: services.catalog) }
    }

    // MARK: Parts

    /// The photo from edge to edge. Pulling the page down stretches it rather than
    /// opening a gap above it.
    private var heroPhoto: some View {
        ProductGallery(item: item, photos: [item.imageUrl].compactMap(\.self), cornerRadius: 0)
            .aspectRatio(4 / 5, contentMode: .fit)
            .visualEffect { [reduceMotion] content, proxy in
                let pull = max(0, proxy.frame(in: .scrollView).minY)
                return content.scaleEffect(reduceMotion ? 1 : 1 + pull / max(proxy.size.height, 1), anchor: .bottom)
            }
    }

    private var picture: some View {
        ProductGallery(item: item, photos: [item.imageUrl].compactMap(\.self))
            .aspectRatio(4 / 5, contentMode: .fit)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text(item.name)
                    .font(.screenTitle)
                    .tracking(-0.5)
                    .accessibilityAddTraits(.isHeader)
                PriceView(item: item, font: .title2.weight(.semibold))
                let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: Spacing.xs))
                layout {
                    StarRating(rating: model.rating)
                    Text("\(model.reviews.value?.count ?? Catalog.details(of: item.id).ratingCount) reviews")
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
                .accessibilityElement(children: .combine)
            }

            VariantPicker(selection: $model.selection, category: item.category)
                .id(Self.pickerID)
                .modifier(Nudge(trigger: nudge, isOff: reduceMotion))
                .accessibilityFocused($isPickerFocused)

            Text(Catalog.details(of: item.id).description)
                .font(.callout)
                .foregroundStyle(Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Label {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(DeliveryOption.standard.arrivalText())
                        .font(.subheadline.weight(.semibold))
                    Text("Free standard delivery from \(Money.text(DeliveryOption.freeShippingThresholdCents))")
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
            } icon: {
                Image(systemName: "shippingbox").foregroundStyle(Color.brand)
            }
            .accessibilityElement(children: .combine)

            DisclosureGroup("Details & Care") {
                Text("\(ProductModel.care(for: item.category))\n\nThis is a demo product: it can be ordered, but nothing is charged or shipped.")
                    .font(.callout)
                    .foregroundStyle(Color.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, Spacing.sm)
            }
            .font(.subheadline.weight(.semibold))
            .tint(Color.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func actions(_ proxy: ScrollViewProxy) -> some View {
        HStack(spacing: Spacing.lg) {
            // At the largest sizes the button needs the whole width; the price is above.
            if !dynamicTypeSize.isAccessibilitySize { VStack(alignment: .leading, spacing: 0) {
                PriceView(item: item, font: .headline, showsDiscount: false)
                if quantityInBag > 0 {
                    Button("\(quantityInBag) in bag") { router.showTab(.cart) }
                        .font(.footnote.weight(.semibold))
                        .buttonStyle(.link)
                        // The bar keeps its height; the tap area reaches into the padding.
                        .padding(.vertical, -Spacing.md)
                        .accessibilityHint("Opens your bag")
                }
            }
            .layoutPriority(1) }
            Button {
                add(proxy)
            } label: {
                if justAdded {
                    Label("Added", systemImage: "checkmark").transition(reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
                } else {
                    Text(buttonTitle).transition(.opacity)
                }
            }
            .buttonStyle(.primary)
            .accessibilityLabel(buttonTitle)
            .task(id: addCount) {
                // Also runs when the page comes back, with nothing new added.
                guard addCount > confirmedAdds else { return justAdded = false }
                confirmedAdds = addCount
                withMotion(.emphasized) { justAdded = true }
                try? await Task.sleep(for: .seconds(1.4))
                if !Task.isCancelled { withMotion(.standard) { justAdded = false } }
            }
            .disabled(model.selection.isSoldOut || !canAddMore)
        }
        .frame(maxWidth: ProductDetailLayout.maxButtonWidth)
    }

    private var buttonTitle: String {
        model.selection.isSoldOut ? String(localized: "Sold Out") : canAddMore ? String(localized: "Add to Bag") : String(localized: "Maximum in Bag")
    }

    private func add(_ proxy: ScrollViewProxy) {
        guard let variant = model.selection.variant else {
            withMotion(.standard) { proxy.scrollTo(Self.pickerID, anchor: .center) }
            nudge += 1
            isPickerFocused = true
            toast(model.selection.missing ?? String(localized: "Choose a size"), type: .info)
            return
        }
        withMotion(.standard) { shop.addToCart(item.id, variant: variant) }
        addCount += 1
        toast(String(localized: "Added \(item.name), \(variant.label)."), type: .success,
              action: ToastAction(title: String(localized: "View Bag")) { router.showTab(.cart) })
    }
}

/// Points at something that needs attention: a short shake, or a blink with Reduce Motion.
private struct Nudge: ViewModifier {
    let trigger: Int
    let isOff: Bool

    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: 0.0, trigger: trigger) { view, value in
            view
                .offset(x: isOff ? 0 : value * 8)
                .opacity(isOff ? 1 - abs(value) * 0.6 : 1)
        } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(1, duration: 0.08)
                CubicKeyframe(-1, duration: 0.1)
                CubicKeyframe(0.6, duration: 0.1)
                CubicKeyframe(0, duration: 0.12)
            }
        }
    }
}

/// Layout choices for the product page, driven by the width it is given so iPad split
/// view, Slide Over and landscape iPhone all get a layout that fits.
nonisolated enum ProductDetailLayout {
    /// From this width the picture and details sit side by side.
    static let sideBySideMinimumWidth: CGFloat = 640
    /// Keeps lines of text a readable length on a full-width iPad.
    static let maxContentWidth: CGFloat = 960
    static let maxButtonWidth: CGFloat = 560

    static func isSideBySide(width: CGFloat) -> Bool {
        width >= sideBySideMinimumWidth
    }
}

#Preview {
    NavigationStack {
        ProductDetailView(item: Catalog.all[0])
    }
    .previewEnvironment()
}
