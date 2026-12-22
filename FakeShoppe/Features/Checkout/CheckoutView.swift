//
//  CheckoutView.swift
//  FakeShoppe
//

import SwiftUI

/// Delivery → Payment → Review, then the confirmation. A sheet over the Bag with its own
/// history, so closing it always leads back to the bag with everything in it.
struct CheckoutView: View {
    @Environment(ShopStore.self) private var shop
    @Environment(ShopServices.self) private var services
    @State private var model: CheckoutModel

    /// - Parameter path: the steps after Delivery that are already open (previews and tests).
    init(name: String, path: [CheckoutModel.Step] = []) {
        let model = CheckoutModel(name: name)
        model.path = path
        _model = State(initialValue: model)
    }

    var body: some View {
        @Bindable var model = model
        Group {
            if let order = model.placedOrder {
                OrderConfirmationView(order: order)
                    .transition(.opacity)
            } else {
                NavigationStack(path: $model.path) {
                    step(.delivery)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                DiscardButton(title: "Close", systemImage: "xmark", hasChanges: model.hasEntries)
                            }
                        }
                        .navigationDestination(for: CheckoutModel.Step.self) { step($0) }
                }
            }
        }
        .animation(Motion.standard, value: model.placedOrder?.id)
        // Swiping down mustn't leave it unclear whether an order was placed, or lose an address.
        .interactiveDismissDisabled(model.isPlacing || (model.hasEntries && model.placedOrder == nil))
        .task {
            shop.onEvent(.startCheckout)
            await model.loadAddresses(from: services.addresses)
        }
    }

    private func step(_ step: CheckoutModel.Step) -> some View {
        Group {
            switch step {
            case .delivery: DeliveryStep(model: model)
            case .payment: PaymentStep(model: model)
            case .review: ReviewStep(model: model)
            }
        }
        .navigationTitle(step.title)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .principal) {
                PageDots(count: CheckoutModel.Step.allCases.count, current: step.rawValue)
            }
        }
        .background(Color.ground)
    }
}

/// A step's content over its button, which stays above the keyboard.
struct CheckoutPage<Content: View, Action: View>: View {
    /// Changing it scrolls back to the top.
    var topTrigger = 0
    @ViewBuilder let content: Content
    @ViewBuilder let action: Action
    @State private var position = ScrollPosition(edge: .top)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) { content }
                .padding(Spacing.lg)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
        }
        .scrollPosition($position)
        .onChange(of: topTrigger) { withMotion(.standard) { position.scrollTo(edge: .top) } }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: Spacing.sm) { action }
                .frame(maxWidth: 640)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.sm)
                .frame(maxWidth: .infinity)
                .background(.bar)
        }
    }
}

/// One of several choices, with a radio mark.
struct ChoiceRow: View {
    let title: String
    let detail: String
    var value: String?
    var symbolName: String?
    let isOn: Bool
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The amount goes under the text when there is no room beside it.
    private var isLarge: Bool { dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: Spacing.md) {
                Image(systemName: isOn ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isOn ? Color.brand : Color.textSecondary)
                    .font(.title3)
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    HStack {
                        if let symbolName, !isLarge { Image(systemName: symbolName) }
                        Text(title)
                    }
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)
                    Text(detail).font(.footnote).foregroundStyle(Color.textSecondary)
                    if let value, isLarge { Text(value).font(.callout).foregroundStyle(Color.textPrimary) }
                }
                Spacer(minLength: Spacing.sm)
                if let value, !isLarge { Text(value).font(.callout).foregroundStyle(Color.textPrimary) }
            }
            .multilineTextAlignment(.leading)
            .padding(Spacing.lg)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(Color.surface, in: RoundedRectangle(Radius.lg))
            .overlay { RoundedRectangle(Radius.lg).strokeBorder(isOn ? Color.brand : Color.hairline, lineWidth: isOn ? 2 : 1) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }
}

private struct DeliveryStep: View {
    @Bindable var model: CheckoutModel
    @Environment(ShopStore.self) private var shop
    @FocusState private var focus: AddressField?

    var body: some View {
        CheckoutPage {
            VStack(alignment: .leading, spacing: Spacing.md) {
                Text("Where to?").font(.section).accessibilityAddTraits(.isHeader)
                ForEach(model.savedAddresses) { saved in
                    ChoiceRow(title: saved.address.name, detail: saved.address.oneLine, value: saved.isDefault ? String(localized: "Default") : nil,
                              isOn: model.selectedAddressID == saved.id) { model.selectedAddressID = saved.id }
                }
                if !model.savedAddresses.isEmpty {
                    ChoiceRow(title: String(localized: "New address"), detail: String(localized: "Send this order somewhere else"),
                              isOn: model.selectedAddressID == nil) { model.selectedAddressID = nil }
                }
                if model.selectedAddressID == nil {
                    AddressForm(draft: $model.draft, focus: $focus)
                    Toggle("Save this address for next time", isOn: $model.savesAddress)
                }
            }
            .animation(Motion.standard, value: model.selectedAddressID)
            VStack(alignment: .leading, spacing: Spacing.md) {
                Text("How fast?").font(.section).accessibilityAddTraits(.isHeader)
                ForEach(DeliveryOption.allCases) { option in
                    let cost = shop.totals(delivery: option).shippingCents
                    ChoiceRow(title: option.title,
                              detail: option.arrivalText(),
                              value: cost == 0 ? String(localized: "Free") : Money.text(cost), symbolName: option.symbolName,
                              isOn: model.delivery == option) { model.delivery = option }
                }
            }
        } action: {
            Button("Continue to Payment") {
                focus = nil
                // Moving focus also moves VoiceOver to the field that needs fixing.
                if let field = model.finishDelivery() { focus = field }
            }
            .buttonStyle(.primary)
        }
    }
}

private struct PaymentStep: View {
    @Bindable var model: CheckoutModel
    @FocusState private var focus: Bool?

    var body: some View {
        CheckoutPage {
            Label {
                Text("This is a demo shop. Nothing is charged, and card numbers aren't saved or sent. Please don't enter a real card.")
            } icon: {
                Image(systemName: "info.circle.fill").foregroundStyle(Color.brand)
            }
            .font(.callout)
            .padding(Spacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.brandSoft, in: RoundedRectangle(Radius.lg))

            FormField(label: String(localized: "Demo card number"), text: $model.card.number, prompt: DemoCard.example,
                      helper: String(localized: "Any published test number works."), keyboard: .numberPad,
                      error: $model.cardError, focus: $focus, field: true)
                .onChange(of: model.card.number) { _, text in
                    let formatted = DemoCard.formatted(text)
                    if formatted != text { model.card.number = formatted }
                    model.cardError = ""
                }
            Button("Fill In the Demo Card") {
                model.card.number = DemoCard.example
                focus = nil
            }
            .buttonStyle(.secondary)
        } action: {
            Button("Review Order") {
                if !model.finishPayment() { focus = true }
            }
            .buttonStyle(.primary)
        }
    }
}

private struct ReviewStep: View {
    let model: CheckoutModel
    @Environment(ShopStore.self) private var shop
    @Environment(ShopServices.self) private var services
    @Environment(OrderStore.self) private var orders
    @Environment(SessionStore.self) private var session
    @Environment(FlashSaleStore.self) private var flashSaleStore
    @Environment(\.flashSale) private var flashSale
    @Environment(\.dismiss) private var dismiss
    @AccessibilityFocusState private var isErrorFocused: Bool
    /// Each one scrolls up to the message, which is above the summary.
    @State private var failures = 0

    private var errorText: String? {
        switch model.failure {
        case nil: nil
        case .priceChanged(let total?):
            String(localized: "Your bag was updated: a price changed while you were checking out. The total was \(Money.text(model.previousTotalCents ?? 0)) and is now \(Money.text(total)).")
        case .outOfStock(let id):
            shop.catalog.item(id: id).map { String(localized: "\($0.name) just sold out in your size. Change your bag to continue.") }
                ?? String(localized: "Something in your bag just sold out in your size. Change your bag to continue.")
        case .invalidPromoCode, .expiredPromoCode:
            String(localized: "Your promo code no longer works, so it was removed. Check the new total.")
        case let failure?: failure.message
        }
    }

    private var needsBagEdit: Bool {
        switch model.failure {
        case .outOfStock, .emptyBag: true
        default: false
        }
    }

    var body: some View {
        CheckoutPage(topTrigger: failures) {
            if let errorText {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Label(errorText, systemImage: "exclamationmark.circle.fill")
                        .foregroundStyle(Color.danger)
                        .accessibilityFocused($isErrorFocused)
                    if needsBagEdit { Button("Edit Bag") { dismiss() }.buttonStyle(.secondary) }
                }
                .font(.callout)
            }
            section(String(localized: "Deliver to"), step: .delivery) {
                Text(model.address.name).font(.callout.weight(.semibold))
                Text(model.address.oneLine)
                Text("\(model.delivery.title) · \(model.delivery.estimateText())").foregroundStyle(Color.textSecondary)
            }
            section(String(localized: "Pay with"), step: .payment) { Text(model.card.label) }
            section(String(localized: "Items"), step: nil) {
                ForEach(shop.cart) { line in
                    if let item = shop.catalog.item(id: line.itemID) {
                        ProductRow(item: item, detail: [line.variant?.label, String(localized: "Qty \(line.quantity)")].compactMap(\.self).joined(separator: " · "),
                                   price: Money.text(flashSale.currentPriceCents(for: item) * line.quantity))
                    }
                }
            }
            OrderSummaryCard(totals: shop.totals(delivery: model.delivery), promo: shop.promo, delivery: model.delivery,
                             agreedTotalCents: model.agreedTotalCents, showsFreeShippingBar: false)
            Text("Demo order: nothing is charged or shipped.")
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)
        } action: {
            Button("Place Order · \(Money.text(model.totalCents(in: shop)))") { place() }
                .buttonStyle(.primary)
                .isLoading(model.isPlacing)
                .disabled(shop.cart.isEmpty)
        }
        .navigationBarBackButtonHidden(model.isPlacing)
    }

    private func place() {
        Task {
            await model.placeOrder(shop: shop, userID: session.currentUser?.id, orders: services.orders, addresses: services.addresses)
            if let order = model.placedOrder {
                orders.add(order)
                await orders.load()
            } else if model.failure != nil {
                failures += 1
                isErrorFocused = true
                if case .priceChanged = model.failure { await flashSaleStore.refresh() }
            }
        }
    }

    private func section(_ title: String, step: CheckoutModel.Step?, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                Text(title).font(.section).accessibilityAddTraits(.isHeader)
                Spacer()
                if let step {
                    Button("Edit") { model.edit(step) }
                        .buttonStyle(.link)
                        .accessibilityLabel("Edit \(step.title.lowercased())")
                }
            }
            VStack(alignment: .leading, spacing: Spacing.xs, content: content)
                .font(.callout)
                .foregroundStyle(Color.textPrimary)
                .padding(Spacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.surface, in: RoundedRectangle(Radius.lg))
        }
    }
}

#Preview {
    CheckoutView(name: "Ada Lovelace").previewEnvironment()
}
