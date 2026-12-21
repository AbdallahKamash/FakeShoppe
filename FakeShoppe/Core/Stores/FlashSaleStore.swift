//
//  FlashSaleStore.swift
//  FakeShoppe
//

import Foundation
import Observation
import os

/// When the flash sale ends, from the server, so the Shop's countdown is real.
/// The server restarts the sale within 5 minutes of it ending, so after the end
/// passes this asks again.
@Observable
final class FlashSaleStore {
    /// nil until loaded, or when there's no sale (the countdown then falls back to
    /// the top of the next hour).
    private(set) var endsAt: Date?

    @ObservationIgnored private let service: any PromotionService
    @ObservationIgnored private let retryDelay: Duration

    init(service: any PromotionService, retryDelay: Duration = .seconds(60)) {
        self.service = service
        self.retryDelay = retryDelay
    }

    /// Loads the end time once. Returns false if the server couldn't be reached.
    @discardableResult
    func refresh() async -> Bool {
        do {
            endsAt = try await service.flashSaleEnd()
            return true
        } catch {
            Logger.app.error("Loading the flash sale failed: \(String(describing: error), privacy: .public)")
            return false
        }
    }

    /// Keeps `endsAt` current for as long as the calling task runs (the app's root view):
    /// loads it, waits for the sale to end, then loads the next one.
    func run(now: () -> Date = Date.init) async {
        while !Task.isCancelled {
            let loaded = await refresh()
            let wait: Duration
            if loaded, let endsAt, endsAt > now() {
                wait = .seconds(endsAt.timeIntervalSince(now())) + .seconds(5)
            } else {
                wait = retryDelay
            }
            try? await Task.sleep(for: wait)
        }
    }
}
