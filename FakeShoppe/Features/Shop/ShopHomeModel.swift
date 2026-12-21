//
//  ShopHomeModel.swift
//  FakeShoppe
//

import Foundation
import Observation
import os

/// The Shop's content. Sections load side by side and fail on their own, so one
/// failing never blanks the page. The last good answer is kept in a file and shown
/// at once; with neither network nor file, the catalog bundled with the app stands in.
@Observable
final class ShopHomeModel {
    private(set) var collections: ViewState<[ShopCollection]> = .idle
    private(set) var announcements: ViewState<[Announcement]> = .idle

    nonisolated struct Cache: Codable {
        var collections: [ShopCollection]?
        var announcements: [Announcement]?
    }

    @ObservationIgnored private var cache: CodableFile<Cache>?

    /// Shows what is saved, then loads. Does nothing if already loaded (use `refresh`).
    func load(from services: ShopServices) async {
        guard case .idle = collections else { return }
        let file = CodableFile<Cache>("shop-home", in: services.cacheDirectory)
        cache = file
        let saved = file.load()
        collections = saved?.collections.map(ViewState.loaded) ?? .loading
        announcements = saved?.announcements.map(ViewState.loaded) ?? .loading
        await refresh(from: services)
    }

    /// Loads everything again, keeping what is on screen until the answers arrive.
    func refresh(from services: ShopServices) async {
        async let newCollections = result("collections") { try await services.catalog.collections() }
        async let newAnnouncements = result("announcements") { try await services.catalog.announcements() }
        let (loadedCollections, loadedAnnouncements) = await (newCollections, newAnnouncements)
        // Pulling to refresh and leaving cancels the requests; that isn't a failure.
        if Task.isCancelled, collections.value != nil { return }

        if let loadedCollections, !loadedCollections.isEmpty {
            collections = .loaded(loadedCollections)
        } else if collections.value == nil {
            collections = .loaded(Catalog.collections)
        }
        if let loadedAnnouncements {
            announcements = .loaded(loadedAnnouncements)
        } else if announcements.value == nil {
            announcements = .loaded(Catalog.announcements)
        }
        if loadedCollections != nil || loadedAnnouncements != nil {
            cache?.save(Cache(collections: collections.value, announcements: announcements.value))
        }
    }

    private func result<Value: Sendable>(_ section: String, _ load: @MainActor @Sendable () async throws -> Value) async -> Value? {
        do {
            return try await load()
        } catch {
            Logger.app.error("Loading the shop's \(section, privacy: .public) failed: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    func collection(_ slug: String) -> ShopCollection? {
        collections.value?.first { $0.slug == slug }
    }
}
