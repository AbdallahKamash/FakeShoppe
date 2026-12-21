//
//  OrderStore.swift
//  FakeShoppe
//

import Foundation
import Observation
import os

/// The signed-in user's orders, kept current while the app runs and readable offline.
/// Shared by the Profile tab's counts, the order screens and reviews.
@Observable
final class OrderStore {
    /// Newest first.
    private(set) var orders: [Order] = []
    private(set) var state: ViewState<Bool> = .idle
    private(set) var reviewed: Set<OrderLineID> = []

    @ObservationIgnored private let service: any OrderService
    @ObservationIgnored private let file: CodableFile<Snapshot>
    @ObservationIgnored private var userID: String?

    nonisolated struct Snapshot: Codable {
        let userID: String
        let orders: [Order]
    }

    init(service: any OrderService, directory: URL) {
        self.service = service
        file = CodableFile("orders", in: directory)
    }

    func order(id: UUID) -> Order? { orders.first { $0.id == id } }

    func count(_ statuses: Order.Status...) -> Int { orders.count { statuses.contains($0.status) } }

    /// Delivered items that haven't been reviewed, newest order first.
    var toReview: [OrderItem] {
        orders.filter { $0.status == .delivered }.flatMap { $0.items ?? [] }.filter { item in
            item.productId != nil && !reviewed.contains(OrderLineID(orderID: item.orderId, line: item.line))
        }
    }

    /// Shows the saved orders, loads the latest, then reloads whenever one changes.
    /// Runs until the calling task is cancelled (another user, or signing out).
    func follow(userID: String?) async {
        if userID != self.userID { forget() }
        self.userID = userID
        guard let userID else {
            file.remove()
            return
        }
        if let saved = file.load(), saved.userID == userID { orders = saved.orders }
        while !Task.isCancelled {
            await load()
            for await _ in service.changes() {
                guard !Task.isCancelled else { return }
                await load()
            }
            // The connection ended; try again in a while.
            try? await Task.sleep(for: .seconds(60))
        }
    }

    func load() async {
        guard let userID else { return }
        if orders.isEmpty { state = .loading }
        do {
            let latest = try await service.orders()
            guard userID == self.userID else { return }
            if latest != orders {
                orders = latest
                file.save(Snapshot(userID: userID, orders: latest))
            }
            state = .loaded(true)
        } catch is CancellationError {
            return
        } catch {
            guard userID == self.userID else { return }
            state = .failed(AppError(error, log: .app).message)
        }
        // Only decides what is offered for review, so a failure just keeps the last answer.
        if let lines = try? await service.reviewedLines(), userID == self.userID { reviewed = lines }
    }

    /// Shows an order at once, before the next load.
    func add(_ order: Order) {
        guard self.order(id: order.id) == nil else { return }
        orders.insert(order, at: 0)
    }

    func review(_ line: OrderLineID, rating: Int, text: String) async throws {
        do {
            try await service.submitReview(line, rating: rating, text: text)
        } catch OrderFailure.alreadyReviewed {
            reviewed.insert(line)
            throw OrderFailure.alreadyReviewed
        }
        reviewed.insert(line)
    }

    private func forget() {
        orders = []
        reviewed = []
        state = .idle
    }
}
