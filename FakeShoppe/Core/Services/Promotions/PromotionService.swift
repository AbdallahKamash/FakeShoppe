//
//  PromotionService.swift
//  FakeShoppe
//

import Foundation

/// The shop's promotions (`promotions` table). Live: `SupabasePromotionService`;
/// fake: `InMemoryPromotionService`.
protocol PromotionService: AnyObject {
    /// When the current flash sale ends; nil if there isn't one.
    func flashSaleEnd() async throws -> Date?
}
