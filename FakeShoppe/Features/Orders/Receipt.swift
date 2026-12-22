//
//  Receipt.swift
//  FakeShoppe
//

import SwiftUI
import UniformTypeIdentifiers

/// An order as a one-page PDF, to share or keep.
struct Receipt: Transferable {
    let order: Order

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .pdf) { receipt in await receipt.pdf() }
            .suggestedFileName { "FakeShoppe \($0.order.number).pdf" }
    }

    /// Drawn as text and lines, not as a picture, so it can be searched and printed sharply.
    @MainActor
    func pdf() -> Data {
        let renderer = ImageRenderer(content: ReceiptPage(order: order))
        renderer.proposedSize = ProposedViewSize(width: ReceiptPage.width, height: nil)
        let data = NSMutableData()
        renderer.render { size, draw in
            var page = CGRect(x: 0, y: 0, width: size.width, height: max(size.height, ReceiptPage.minimumHeight))
            guard let consumer = CGDataConsumer(data: data),
                  let context = CGContext(consumer: consumer, mediaBox: &page, nil) else { return }
            context.beginPDFPage(nil)
            // A short receipt starts at the top of the page.
            context.translateBy(x: 0, y: page.height - size.height)
            draw(context)
            context.endPDFPage()
            context.closePDF()
        }
        return data as Data
    }
}

/// What the receipt says. Always on white with normal text sizes: it is paper, not a screen.
struct ReceiptPage: View {
    /// A4, in points.
    static let width: CGFloat = 595
    static let minimumHeight: CGFloat = 842

    let order: Order

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: "FakeShoppe").font(.brand(28, .title).weight(.heavy)).foregroundStyle(Color.brandBand)
                Spacer()
                Text("Receipt").font(.title3)
            }
            HStack(alignment: .top) {
                block(String(localized: "Order"), [order.number, order.placedAt.formatted(date: .long, time: .omitted)])
                Spacer()
                if let address = order.address {
                    block(order.isPickup ? String(localized: "Pickup") : String(localized: "Delivery"), [address.name, address.oneLine])
                        .frame(maxWidth: 240, alignment: .leading)
                }
            }
            VStack(spacing: 10) {
                ForEach(order.items ?? [], id: \.line) { line in
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: line.name)
                            if let variant = line.variant { Text(verbatim: variant.label).font(.caption).foregroundStyle(.secondary) }
                        }
                        Spacer()
                        Text("\(line.quantity) × \(Money.text(line.priceCents))").foregroundStyle(.secondary)
                        Text(Money.text(line.priceCents * line.quantity)).fixedSize().frame(minWidth: 90, alignment: .trailing)
                    }
                    Divider()
                }
                total(String(localized: "Subtotal"), order.subtotalCents)
                if order.discountCents > 0 { total(String(localized: "Code \(order.promoCode ?? "")"), -order.discountCents) }
                total(String(localized: "Delivery"), order.shippingCents)
                total(String(localized: "Total"), order.totalCents).font(.headline)
            }
            if let payment = order.paymentLabel { block(String(localized: "Payment"), [payment]) }
            Text("FakeShoppe is a demo. Nothing was charged and nothing is shipped, so this is not a tax document.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .font(.callout)
        .monospacedDigit()
        .padding(48)
        .frame(width: Self.width, alignment: .leading)
        .background(.white)
        .environment(\.colorScheme, .light)
        .environment(\.dynamicTypeSize, .large)
        .environment(\.layoutDirection, Locale.current.language.characterDirection == .rightToLeft ? .rightToLeft : .leftToRight)
    }

    private func block(_ title: String, _ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            ForEach(lines, id: \.self) { Text(verbatim: $0) }
        }
    }

    private func total(_ title: String, _ cents: Int) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(cents < 0 ? "−" + Money.text(-cents) : cents == 0 ? String(localized: "Free") : Money.text(cents))
        }
    }
}
