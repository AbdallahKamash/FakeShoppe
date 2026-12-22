//
//  OrderLiveActivity.swift
//  FakeShoppe
//

import ActivityKit
import SwiftUI
import WidgetKit

struct OrderLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: OrderActivityAttributes.self) { context in
            VStack(alignment: .leading, spacing: Spacing.md) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(context.state.title).font(.hero)
                        Text(context.isStale ? String(localized: "Open FakeShoppe for the latest") : context.state.detail)
                            .font(.subheadline)
                            .foregroundStyle(Color.onBrandSecondary)
                    }
                    Spacer()
                    Image(systemName: context.state.symbolName).font(.title.weight(.semibold)).accessibilityHidden(true)
                }
                StepBar(step: context.state.step)
                Text("Order \(context.attributes.number)").font(.footnote).foregroundStyle(Color.onBrandSecondary)
            }
            .foregroundStyle(Color.onBrand)
            .padding(Spacing.lg)
            .activityBackgroundTint(Color.brandBand)
            .activitySystemActionForegroundColor(Color.onBrand)
            .widgetURL(ShopLink.order(context.attributes.orderID))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.state.symbolName).font(.title2.weight(.semibold)).foregroundStyle(Color.sticker).accessibilityHidden(true)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(context.state.step) of \(DeliveryProgress.stepCount)").font(.footnote.monospacedDigit())
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text(context.state.title).font(.section)
                        Text(context.state.detail).font(.footnote).foregroundStyle(.secondary)
                        StepBar(step: context.state.step, done: .sticker, rest: .white.opacity(0.25))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } compactLeading: {
                Image(systemName: context.state.symbolName).foregroundStyle(Color.sticker).accessibilityLabel(context.state.title)
            } compactTrailing: {
                Text("\(context.state.step)/\(DeliveryProgress.stepCount)").monospacedDigit()
                    .accessibilityLabel("Step \(context.state.step) of \(DeliveryProgress.stepCount)")
            } minimal: {
                Image(systemName: context.state.symbolName).foregroundStyle(Color.sticker)
                    .accessibilityLabel("Order: \(context.state.title)")
            }
            .widgetURL(ShopLink.order(context.attributes.orderID))
        }
    }
}

#Preview("Lock Screen", as: .content, using: OrderActivityAttributes(orderID: UUID(), number: "FS-10482")) {
    OrderLiveActivity()
} contentStates: {
    DeliveryProgress(step: 1, title: "Placed", detail: "Arrives tomorrow", symbolName: "checkmark")
    DeliveryProgress(step: 4, title: "Out for Delivery", detail: "Arrives today", symbolName: "truck.box")
}
