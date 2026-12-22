//
//  FlashSaleWidget.swift
//  FakeShoppe
//

import SwiftUI
import WidgetKit

struct FlashSaleWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKind.sale, provider: ShopTimeline()) { entry in
            FlashSaleWidgetView(entry: entry)
                .containerBackground(Color.brandBand, for: .widget)
                .widgetURL(ShopLink.sale)
        }
        .configurationDisplayName("Flash Sale")
        .description("How long the sale still runs.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

struct FlashSaleWidgetView: View {
    let entry: ShopEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var end: Date? { entry.snapshot.isSaleRunning(at: entry.date) ? entry.snapshot.saleEndsAt : nil }

    var body: some View {
        switch family {
        case .accessoryInline:
            if let end { Text("Sale ends in \(clock(end))") } else { Text("No sale right now") }
        case .accessoryRectangular:
            VStack(alignment: .leading) {
                Text("Flash Sale").font(.headline).widgetAccentable()
                if let end { Text("Ends in \(clock(end))").monospacedDigit() } else { Text("No sale right now") }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            VStack(alignment: .leading, spacing: Spacing.xs) {
                if end != nil {
                    // A tinted Home Screen would fill the sticker in and hide its words.
                    if renderingMode == .fullColor { Sticker(text: "Up to 20% off") } else { Text("Up to 20% off").font(.footnote.bold()) }
                }
                Spacer(minLength: 0)
                Text("Flash Sale").font(family == .systemSmall ? .section : .display).minimumScaleFactor(0.6).lineLimit(2)
                if let end {
                    clock(end).font(.title2.bold().monospacedDigit()).lineLimit(1).minimumScaleFactor(0.6)
                } else {
                    Text("Back soon").foregroundStyle(Color.onBrandSecondary)
                }
            }
            .foregroundStyle(Color.onBrand)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }

    /// The system counts this down by itself.
    private func clock(_ end: Date) -> Text { Text(timerInterval: entry.date...end, countsDown: true) }
}

#Preview(as: .systemSmall) { FlashSaleWidget() } timeline: { ShopEntry(date: .now, snapshot: .sample) }
