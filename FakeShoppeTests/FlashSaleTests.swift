//
//  FlashSaleTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Flash sale")
struct FlashSaleTests {
    @Test("The countdown's end time comes from the server")
    func loadsEnd() async {
        let end = Date(timeIntervalSince1970: 2_000_000_000)
        let store = FlashSaleStore(service: InMemoryPromotionService(saleEnd: end))
        #expect(await store.refresh())
        #expect(store.endsAt == end)
    }

    @Test("Offline, the last known end time stays")
    func keepsEndWhenOffline() async {
        let end = Date(timeIntervalSince1970: 2_000_000_000)
        let service = InMemoryPromotionService(saleEnd: end)
        let store = FlashSaleStore(service: service)
        await store.refresh()
        service.nextError = URLError(.notConnectedToInternet)
        #expect(await store.refresh() == false)
        #expect(store.endsAt == end)
    }

    @Test("After the sale ends, it asks again and picks up the restarted sale")
    func reloadsAfterEnd() async throws {
        let service = InMemoryPromotionService(saleEnd: .now.addingTimeInterval(-60))
        let store = FlashSaleStore(service: service, retryDelay: .milliseconds(10))
        let task = Task { await store.run() }
        try await Task.sleep(for: .milliseconds(30))
        let restarted = Date.now.addingTimeInterval(24 * 60 * 60)
        service.saleEnd = restarted
        try await Task.sleep(for: .milliseconds(60))
        task.cancel()
        #expect(service.fetchCount >= 2)
        #expect(store.endsAt == restarted)
    }
}
