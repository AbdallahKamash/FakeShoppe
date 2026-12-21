//
//  InMemoryPromotionService.swift
//  FakeShoppe
//

import Foundation

/// A `PromotionService` with a fixed answer, for previews, the offline demo and tests.
final class InMemoryPromotionService: PromotionService {
    var saleEnd: Date?
    /// Thrown by the next call when set, then cleared.
    var nextError: Error?
    private(set) var fetchCount = 0

    /// By default the sale ends 24 hours after the app starts, like the server's.
    init(saleEnd: Date? = .now.addingTimeInterval(24 * 60 * 60)) {
        self.saleEnd = saleEnd
    }

    func flashSaleEnd() async throws -> Date? {
        fetchCount += 1
        if let error = nextError {
            nextError = nil
            throw error
        }
        return saleEnd
    }
}
