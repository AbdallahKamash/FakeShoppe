//
//  FlashSaleStore.swift
//  FakeShoppe
//

import Foundation
import Observation
import os

/// The flash sale and when it ends, from the server, so the countdown and the sale
/// prices are real. When the end passes the sale stops at once; the server restarts it
/// within 5 minutes, so this keeps asking for the next one.
@Observable
final class FlashSaleStore {
    private(set) var sale: FlashSale

    /// nil until loaded, or when there's no sale.
    var endsAt: Date? { sale.endsAt }

    @ObservationIgnored private let service: any PromotionService
    @ObservationIgnored private let retryDelay: Duration

    init(service: any PromotionService, sale: FlashSale = .bundled, retryDelay: Duration = .seconds(60)) {
        self.service = service
        self.sale = sale
        self.retryDelay = retryDelay
    }

    /// Loads the end time once. Returns false if the server couldn't be reached.
    @discardableResult
    func refresh(now: Date = .now) async -> Bool {
        do {
            let end = try await service.flashSaleEnd()
            sale.endsAt = end
            sale.isRunning = end.map { $0 > now } ?? false
            return true
        } catch {
            Logger.app.error("Loading the flash sale failed: \(String(describing: error), privacy: .public)")
            expireIfNeeded(now: now)
            return false
        }
    }

    /// Ends the sale once its time has passed, with or without the network.
    func expireIfNeeded(now: Date = .now) {
        if let end = sale.endsAt, end <= now { sale.isRunning = false }
    }

    /// Keeps the sale current for as long as the calling task runs (the app's root view):
    /// loads it, waits for it to end, stops it, then loads the next one.
    func run(now: () -> Date = Date.init) async {
        while !Task.isCancelled {
            let loaded = await refresh(now: now())
            if loaded, sale.isRunning, let endsAt = sale.endsAt {
                try? await Task.sleep(for: .seconds(max(0, endsAt.timeIntervalSince(now()))))
                expireIfNeeded(now: now())
                try? await Task.sleep(for: .seconds(5))
            } else {
                try? await Task.sleep(for: retryDelay)
            }
        }
    }
}
