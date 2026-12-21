//
//  SharedStore.swift
//  FakeShoppe
//

import Foundation

/// What the widgets show: a small copy the app writes, never the app's own data.
nonisolated struct WidgetSnapshot: Codable, Equatable, Sendable {
    struct Product: Codable, Equatable, Identifiable, Sendable {
        let id: String
        let name: String
        let price: String
    }

    /// The order on its way, as far as a widget needs to know.
    struct Delivery: Codable, Equatable, Sendable {
        let id: UUID
        let number: String
        let progress: DeliveryProgress
    }

    var saleEndsAt: Date?
    var delivery: Delivery?
    var picks: [Product] = []
    var wishlist: [Product] = []

    func isSaleRunning(at date: Date) -> Bool { saleEndsAt.map { $0 > date } ?? false }
}

/// Where a delivery is, ready to show: in widgets and in the Live Activity.
nonisolated struct DeliveryProgress: Codable, Hashable, Sendable {
    static let stepCount = 5

    /// 1 (placed) to 5 (delivered).
    let step: Int
    let title: String
    let detail: String
    let symbolName: String

    var isDone: Bool { step >= Self.stepCount }
}

/// The folder the app and its widgets share (an App Group).
nonisolated struct SharedStore: Sendable {
    static let groupID = "group.com.kamash.FakeShoppe"

    let directory: URL

    /// nil only when the app was signed without its App Group.
    static var group: SharedStore? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID).map(SharedStore.init(directory:))
    }

    private var snapshotURL: URL { directory.appending(path: "widgets.json") }
    private var heartsURL: URL { directory.appending(path: "pending-hearts.json") }
    private var photosURL: URL { directory.appending(path: "photos", directoryHint: .isDirectory) }

    func photoURL(of productID: String) -> URL { photosURL.appending(path: "\(productID).jpg") }

    var snapshot: WidgetSnapshot { read(WidgetSnapshot.self, from: snapshotURL) ?? WidgetSnapshot() }

    func save(_ snapshot: WidgetSnapshot) throws { try write(snapshot, to: snapshotURL) }

    func savePhoto(_ jpeg: Data, of productID: String) throws {
        try FileManager.default.createDirectory(at: photosURL, withIntermediateDirectories: true)
        try jpeg.write(to: photoURL(of: productID), options: .atomic)
    }

    // MARK: Hearts tapped in a widget

    /// Saved (true) or removed (false) in a widget, by product, until the app has taken them over.
    var pendingHearts: [String: Bool] { read([String: Bool].self, from: heartsURL) ?? [:] }

    func setHeart(_ isSaved: Bool, of productID: String) throws {
        var hearts = pendingHearts
        hearts[productID] = isSaved
        try write(hearts, to: heartsURL)
    }

    /// Hands over the waiting hearts and forgets them.
    func takePendingHearts() -> [String: Bool] {
        let hearts = pendingHearts
        try? FileManager.default.removeItem(at: heartsURL)
        return hearts
    }

    /// Whether a wishlist product still shows as saved, counting taps the app hasn't seen.
    func isSaved(_ productID: String) -> Bool { pendingHearts[productID] ?? true }

    /// Signing out: nothing of the account stays for the widgets.
    func clear() {
        for url in [snapshotURL, heartsURL, photosURL] { try? FileManager.default.removeItem(at: url) }
    }

    private func read<Value: Decodable>(_ type: Value.Type, from url: URL) -> Value? {
        (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(type, from: $0) }
    }

    private func write(_ value: some Encodable, to url: URL) throws {
        try JSONEncoder().encode(value).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
