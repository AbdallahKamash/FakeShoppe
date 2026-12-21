//
//  Controls.swift
//  FakeShoppe
//

import SwiftUI
import WidgetKit

struct BagControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: WidgetKind.bagControl) {
            ControlWidgetButton(action: OpenBagIntent()) { Label("Open Bag", systemImage: "bag") }
        }
        .displayName("Open Bag")
        .description("Opens your FakeShoppe bag.")
    }
}

struct ScanControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: WidgetKind.scanControl) {
            ControlWidgetButton(action: ScanCodeIntent()) { Label("Scan Code", systemImage: "barcode.viewfinder") }
        }
        .displayName("Scan Code")
        .description("Scans a product code in FakeShoppe.")
    }
}
