//
//  OrderWidget.swift
//  FakeShoppe
//

import SwiftUI
import WidgetKit

struct OrderWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKind.order, provider: ShopTimeline()) { entry in
            OrderWidgetView(delivery: entry.snapshot.delivery)
                .containerBackground(Color.brandBand, for: .widget)
                .widgetURL(entry.snapshot.delivery.map { ShopLink.order($0.id) } ?? ShopLink.shop)
        }
        .configurationDisplayName("My Order")
        .description("Where your latest order is.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular])
    }
}

struct OrderWidgetView: View {
    let delivery: WidgetSnapshot.Delivery?
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            Gauge(value: Double(delivery?.progress.step ?? 0), in: 0...Double(DeliveryProgress.stepCount)) {
                Image(systemName: delivery?.progress.symbolName ?? "bag")
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .accessibilityLabel(delivery.map { "Order: \($0.progress.title)" } ?? "No order on its way")
        case .accessoryRectangular:
            VStack(alignment: .leading) {
                Label(delivery?.progress.title ?? String(localized: "No order on its way"), systemImage: delivery?.progress.symbolName ?? "bag")
                    .font(.headline)
                    .widgetAccentable()
                if let delivery { Text(delivery.progress.detail) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Image(systemName: delivery?.progress.symbolName ?? "bag").font(.title2.weight(.semibold)).accessibilityHidden(true)
                Spacer(minLength: 0)
                Text(delivery?.progress.title ?? String(localized: "Nothing on its way")).font(.section).minimumScaleFactor(0.6).lineLimit(2)
                if let delivery {
                    Text(delivery.progress.detail).font(.footnote).foregroundStyle(Color.onBrandSecondary).lineLimit(2)
                    StepBar(step: delivery.progress.step)
                } else {
                    Text("Your next order shows here.").font(.footnote).foregroundStyle(Color.onBrandSecondary)
                }
            }
            .foregroundStyle(Color.onBrand)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
}

#Preview(as: .systemMedium) { OrderWidget() } timeline: { ShopEntry(date: .now, snapshot: .sample) }
