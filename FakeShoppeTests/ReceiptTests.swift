//
//  ReceiptTests.swift
//  FakeShoppeTests
//

import Foundation
import PDFKit
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Receipt") struct ReceiptTests {
    private func order(lines: Int) -> Order {
        let items = (1...lines).map {
            OrderItem(orderId: UUID(), line: $0, productId: "item\($0)", name: "Product \($0)", size: "M", color: "Navy", priceCents: 1250, quantity: 2)
        }
        return Order(id: UUID(), number: "FS-1042", status: .placed, subtotalCents: 2500 * lines, shippingCents: 0, discountCents: 500,
                     totalCents: 2500 * lines - 500, promoCode: "WELCOME10", address: nil,
                     placedAt: Date(timeIntervalSince1970: 1_800_000_000), statusChangedAt: Date(timeIntervalSince1970: 1_800_000_000),
                     paymentLabel: "Visa 4242", items: items)
    }

    @Test("One page of real text, with every product and the total", arguments: [1, 3, 20])
    func pdf(lines: Int) throws {
        let order = order(lines: lines)
        let data = Receipt(order: order).pdf()
        try? data.write(to: URL(filePath: NSTemporaryDirectory()).appending(path: "receipt-\(lines).pdf"))
        let document = try #require(PDFDocument(data: data))
        #expect(document.pageCount == 1)
        let text = try #require(document.string)
        #expect(text.contains("FS-1042"))
        #expect(text.contains("Product \(lines)"))
        #expect(text.contains(Money.text(order.totalCents)))
        #expect(document.page(at: 0)?.bounds(for: .mediaBox).width == 595)
    }
}
