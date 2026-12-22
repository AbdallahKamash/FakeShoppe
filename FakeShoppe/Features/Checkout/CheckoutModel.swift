//
//  CheckoutModel.swift
//  FakeShoppe
//

import Foundation
import Observation
import os

/// The checkout: Delivery, then Payment, then Review, then the placed order. What was
/// entered stays when a step or the order fails.
@Observable
final class CheckoutModel {
    enum Step: Int, CaseIterable, Hashable {
        case delivery, payment, review

        var title: String {
            switch self {
            case .delivery: String(localized: "Delivery")
            case .payment: String(localized: "Payment")
            case .review: String(localized: "Review")
            }
        }
    }

    /// The steps after Delivery that are open.
    var path: [Step] = []

    var savedAddresses: [SavedAddress] = []
    /// nil while a new address is being typed.
    var selectedAddressID: UUID?
    var draft: AddressDraft
    /// Whether a new address is kept in the account.
    var savesAddress = true
    var delivery: DeliveryOption = .standard { didSet { agreedTotalCents = nil } }
    var card = DemoCard()
    var cardError = ""

    private(set) var isPlacing = false
    private(set) var failure: OrderFailure?
    /// What the total was before the server reported another one.
    private(set) var previousTotalCents: Int?
    /// The server's total, once the shopper has been shown it.
    private(set) var agreedTotalCents: Int?
    private(set) var placedOrder: Order?

    init(name: String = "") {
        draft = AddressDraft(name: name)
    }

    var step: Step { path.last ?? .delivery }

    /// Whether closing would lose something the shopper typed.
    var hasEntries: Bool {
        [draft.line1, draft.line2, draft.city, draft.postcode, card.number].contains { !$0.isEmpty }
    }

    /// The address the order goes to.
    var address: ShippingAddress {
        savedAddresses.first { $0.id == selectedAddressID }?.address ?? draft.address
    }

    func loadAddresses(from service: any AddressService) async {
        do {
            savedAddresses = try await service.addresses()
            // Unless one was started meanwhile, the default is chosen.
            if draft.line1.isEmpty { selectedAddressID = savedAddresses.first?.id }
        } catch {
            // Typing an address still works.
            Logger.app.error("Loading addresses failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// - Returns: the address field to fix, or nil when Payment opened.
    func finishDelivery() -> AddressField? {
        if selectedAddressID == nil, let field = draft.validate() { return field }
        path = [.payment]
        return nil
    }

    /// - Returns: whether Review opened.
    @discardableResult
    func finishPayment() -> Bool {
        cardError = card.problem ?? ""
        guard cardError.isEmpty else { return false }
        path = [.payment, .review]
        return true
    }

    /// Goes back to `step` to change it.
    func edit(_ step: Step) {
        failure = nil
        path = step == .payment ? [.payment] : []
    }

    func totalCents(in shop: ShopStore) -> Int {
        agreedTotalCents ?? shop.totals(delivery: delivery).totalCents
    }

    /// Places the order. A second call while one is running does nothing, and a retry
    /// carries the same key, so it can't place two.
    func placeOrder(shop: ShopStore, userID: String?, orders: any OrderService, addresses: any AddressService) async {
        guard !isPlacing, placedOrder == nil else { return }
        guard let userID else {
            failure = .notSignedIn
            return
        }
        isPlacing = true
        defer { isPlacing = false }
        failure = nil
        // The server prices its own copy of the bag, so it must have every change.
        await shop.sync(userId: userID)
        guard shop.isSynced else {
            failure = .offline
            return
        }
        let total = totalCents(in: shop)
        do {
            let order = try await orders.placeOrder(OrderRequest(
                address: address, delivery: delivery, promoCode: shop.promo?.code, paymentLabel: card.label,
                expectedTotalCents: total, idempotencyKey: shop.checkoutKey))
            await saveNewAddress(to: addresses)
            placedOrder = order
            await shop.bagWasOrdered()
        } catch let error as OrderFailure {
            failure = error
            switch error {
            case .priceChanged(let newTotal):
                previousTotalCents = total
                agreedTotalCents = newTotal
            case .invalidPromoCode, .expiredPromoCode:
                shop.promo = nil
            default: break
            }
        } catch {
            Logger.app.error("Placing the order failed: \(String(describing: error), privacy: .public)")
            failure = error is URLError ? .offline : .unavailable
        }
    }

    /// The order is placed either way, so a failure is only logged.
    private func saveNewAddress(to service: any AddressService) async {
        guard selectedAddressID == nil, savesAddress else { return }
        do {
            try await service.save(SavedAddress(address: draft.address))
        } catch {
            Logger.app.error("Saving the address failed: \(String(describing: error), privacy: .public)")
        }
    }
}
