//
//  ConnectivityStoreTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

/// A source the test switches by hand, calling the store back right away.
private final class FakeConnectivitySource: ConnectivitySource {
    private var onChange: (@MainActor (Bool) -> Void)?
    private(set) var startCount = 0
    private(set) var cancelCount = 0

    func start(_ onChange: @escaping @MainActor (Bool) -> Void) {
        startCount += 1
        self.onChange = onChange
    }

    func cancel() {
        cancelCount += 1
    }

    /// Reports a status, as `NWPathMonitor` would.
    func report(_ online: Bool) {
        onChange?(online)
    }
}

@MainActor
@Suite("Connectivity store")
struct ConnectivityStoreTests {
    @Test func startsOnlineBeforeTheFirstReport() {
        let source = FakeConnectivitySource()
        let store = ConnectivityStore(source: source)
        #expect(store.isOnline)
        store.start()
        #expect(store.isOnline)
    }

    @Test func goesOfflineThenBackOnline() {
        let source = FakeConnectivitySource()
        let store = ConnectivityStore(source: source)
        store.start()

        source.report(false)
        #expect(!store.isOnline)

        source.report(true)
        #expect(store.isOnline)
    }

    @Test func repeatedReportsKeepTheStatus() {
        let source = FakeConnectivitySource()
        let store = ConnectivityStore(source: source)
        store.start()

        source.report(false)
        source.report(false)
        #expect(!store.isOnline)
        source.report(true)
        source.report(true)
        #expect(store.isOnline)
    }

    @Test func startingTwiceStartsTheSourceOnce() {
        let source = FakeConnectivitySource()
        let store = ConnectivityStore(source: source)
        store.start()
        store.start()
        #expect(source.startCount == 1)
    }

    @Test func stoppingCancelsAndIgnoresLateReports() {
        let source = FakeConnectivitySource()
        let store = ConnectivityStore(source: source)
        store.start()
        store.stop()
        #expect(source.cancelCount == 1)

        // A report already on its way when the monitor was cancelled changes nothing.
        source.report(false)
        #expect(store.isOnline)
    }

    @Test func offlineSourceReportsOfflineAtStart() {
        let store = ConnectivityStore(source: OfflineConnectivitySource())
        #expect(store.isOnline)
        store.start()
        #expect(!store.isOnline)
    }

    @Test func bannerMessageSaysSavedItemsAreShown() {
        #expect(OfflineBanner.message == "You're offline: showing saved items")
    }
}
