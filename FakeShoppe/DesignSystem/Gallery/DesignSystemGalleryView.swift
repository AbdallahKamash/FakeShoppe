//
//  DesignSystemGalleryView.swift
//  FakeShoppe
//

#if DEBUG
import SwiftUI

/// Debug-only: every design-system token and component on one screen, with
/// switches for appearance and text size. Open it with `-DebugScreen gallery`.
struct DesignSystemGalleryView: View {
    /// nil follows the system appearance.
    @State private var scheme: ColorScheme?
    /// nil follows the system text size.
    @State private var textSize: DynamicTypeSize?
    @State private var name = "Ada Lovelace"
    @State private var email = "ada@"
    @State private var emailError = ""
    @State private var password = ""
    @FocusState private var focus: Int?
    @Environment(\.toast) private var toast
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Two columns, or one at accessibility sizes (as on the Shop screen).
    private var gridColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Spacing.md, alignment: .top),
              count: dynamicTypeSize.isAccessibilitySize ? 1 : 2)
    }

    private static let textSizes: [(String, DynamicTypeSize?)] = [
        ("System", nil),
        ("Small", .small), ("Default", .large), ("XXXL", .xxxLarge), ("AX3", .accessibility3), ("AX5", .accessibility5),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    section("Colour") { colours }
                    section("Type") { typeScale }
                    section("Buttons") { buttons }
                    section("Fields") { fields }
                    section("Prices and stickers") { prices }
                    section("Product cards") { cards }
                    section("Category tiles") { categories }
                    section("Promo card") {
                        PromoCard(headline: "Layers for cold mornings", actionTitle: "Shop the edit") {}
                            .padding(Spacing.lg)
                            .background(Color.brandBand, in: RoundedRectangle(Radius.band))
                    }
                    section("Order cards") { orders }
                    section("Rows") {
                        VStack(spacing: 0) {
                            ProductRow(item: Catalog.all[0])
                            Divider()
                            ProductRow(item: Catalog.flashSale[0])
                        }
                        .padding(.horizontal, Spacing.lg)
                        .background(Color.surface, in: RoundedRectangle(Radius.lg))
                    }
                    section("Toasts") { toasts }
                    section("States") { states }
                }
                .padding(Spacing.lg)
            }
            .background(Color.ground)
            .navigationTitle("Design system")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Picker("Appearance", selection: $scheme) {
                        Label("System", systemImage: "circle.lefthalf.filled").tag(ColorScheme?.none)
                        Label("Light", systemImage: "sun.max").tag(ColorScheme?.some(.light))
                        Label("Dark", systemImage: "moon").tag(ColorScheme?.some(.dark))
                    }
                    .pickerStyle(.menu)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Picker("Text size", selection: $textSize) {
                        ForEach(Self.textSizes, id: \.0) { Text($0.0).tag($0.1) }
                    }
                    .pickerStyle(.menu)
                }
            }
        }
        .preferredColorScheme(scheme)
        .dynamicTypeSize(textSize.map { $0...$0 } ?? DynamicTypeSize.xSmall...DynamicTypeSize.accessibility5)
    }

    // MARK: Sections

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(title).font(.section).foregroundStyle(Color.textPrimary)
            content()
        }
    }

    private var colours: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: Spacing.sm)], spacing: Spacing.sm) {
            ForEach(ColorToken.allCases, id: \.self) { token in
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    RoundedRectangle(Radius.md)
                        .fill(Color(token.rawValue))
                        .frame(height: 44)
                        .overlay { RoundedRectangle(Radius.md).strokeBorder(Color.hairline) }
                    Text(token.rawValue).font(.caption).foregroundStyle(Color.textSecondary)
                }
            }
        }
    }

    private var typeScale: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Screen title").font(.screenTitle)
            Text("Hero headline").font(.hero)
            Text("Section header").font(.section)
            Sticker(text: "Sticker")
            Text("Headline").font(.headline)
            Text("Body text for descriptions and forms.").font(.body)
            Text("Subheadline product name").font(.subheadline.weight(.semibold))
            Text("Footnote meta text").font(.footnote).foregroundStyle(Color.textSecondary)
            Text("Caption").font(.caption).foregroundStyle(Color.textSecondary)
        }
        .foregroundStyle(Color.textPrimary)
    }

    private var buttons: some View {
        VStack(spacing: Spacing.md) {
            Button("Primary") {}.buttonStyle(.primary)
            Button("Primary, loading") {}.buttonStyle(.primary).isLoading(true)
            Button("Primary, disabled") {}.buttonStyle(.primary).disabled(true)
            Button("Secondary") {}.buttonStyle(.secondary)
            Button("Secondary, disabled") {}.buttonStyle(.secondary).disabled(true)
            Button("Tertiary") {}.buttonStyle(.tertiary)
            Button("Destructive") {}.buttonStyle(.destructive)
        }
    }

    private var fields: some View {
        VStack(spacing: Spacing.lg) {
            FormField(label: "Name", text: $name, kind: .name, characterLimit: 40, error: .constant(""), focus: $focus, field: 0)
            FormField(label: "Email", text: $email, kind: .email, error: $emailError, focus: $focus, field: 1)
            FormField(label: "Password", text: $password, kind: .password(validatesStrength: true),
                      helper: "At least 8 characters.", error: .constant(""), focus: $focus, field: 2)
        }
        .onAppear { emailError = Validation.invalidEmailMessage }
    }

    private var prices: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            PriceView(price: 45)
            PriceView(item: Catalog.flashSale[0])
            PriceView(item: Catalog.flashSale[1], font: .title3)
            HStack { Sticker(text: "New in"); Sticker(text: "Sale") }
        }
    }

    private var cards: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Spacing.md) {
                    ProductCard(item: Catalog.all[3])
                    ProductCard(item: Catalog.flashSale[0])
                    ProductCard(item: Catalog.all[1])
                }
            }
            .scrollIndicators(.hidden)
            LazyVGrid(columns: gridColumns, spacing: Spacing.lg) {
                ProductCard(item: Catalog.flashSale[2], style: .grid)
                ProductCard(item: Catalog.all[6], style: .grid)
            }
        }
    }

    private var categories: some View {
        LazyVGrid(columns: gridColumns, spacing: Spacing.lg) {
            ForEach(Catalog.categories.prefix(2), id: \.self) { category in
                let items = Catalog.items(in: category)
                CategoryTile(name: category, itemCount: items.count, cover: items.first) {}
            }
        }
    }

    private var orders: some View {
        VStack(spacing: Spacing.md) {
            OrderCard(orderNumber: "FS-10482", status: "Shipped", statusDetail: "Arrives Thursday, 24 December",
                      items: Array(Catalog.all.prefix(3)))
            OrderCard(orderNumber: "FS-10391", status: "Delivered", statusDetail: "Delivered 12 December",
                      isComplete: true, items: Array(Catalog.all.prefix(6)))
        }
    }

    private var toasts: some View {
        VStack(spacing: Spacing.sm) {
            Button("Show success with action") {
                toast("Added Denim Shirt to your Bag.", type: .success, action: ToastAction(title: "View Bag") {})
            }
            .buttonStyle(.secondary)
            Button("Show three at once (queue)") {
                toast("First message")
                toast("Second message", type: .success)
                toast("Couldn't reach the server.", type: .error)
            }
            .buttonStyle(.secondary)
        }
    }

    private var states: some View {
        VStack(spacing: Spacing.lg) {
            LoadingStateView(shape: .rail)
            EmptyStateView(title: "Your Bag is empty", systemImage: "bag",
                           message: "Items you add will show up here.", actionTitle: "Start Shopping") {}
                .frame(height: 320)
            ErrorStateView(message: "Check your connection and try again.") {
                try? await Task.sleep(for: .seconds(1))
            }
            .frame(height: 300)
        }
    }
}

#Preview {
    DesignSystemGalleryView().previewEnvironment()
}
#endif
