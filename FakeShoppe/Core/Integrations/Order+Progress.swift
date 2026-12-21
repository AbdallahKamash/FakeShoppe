//
//  Order+Progress.swift
//  FakeShoppe
//

import Foundation

extension Order {
    /// Where the order is, for widgets and the Live Activity; nil once cancelled.
    var progress: DeliveryProgress? {
        guard let index = Status.journey.firstIndex(of: status) else { return nil }
        return DeliveryProgress(step: index + 1, title: status.title, detail: statusDetail, symbolName: status.symbolName)
    }
}
