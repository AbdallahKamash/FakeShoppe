//
//  LinkInbox.swift
//  FakeShoppe
//

import Foundation
import Observation

/// A link waiting for a window to open it. Intents run before any window may exist, so
/// they leave the link here and the first window takes it.
@MainActor
@Observable
final class LinkInbox {
    static let shared = LinkInbox()
    private(set) var url: URL?

    func deliver(_ url: URL) { self.url = url }

    func take() -> URL? {
        defer { url = nil }
        return url
    }
}
