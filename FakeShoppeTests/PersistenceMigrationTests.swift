//
//  PersistenceMigrationTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

/// App data used to live in UserDefaults; it now moves into files on first launch.
@MainActor
@Suite("Moving app data out of UserDefaults")
struct PersistenceMigrationTests {
    private let directory = URL.temporaryDirectory.appending(path: "MigrationTests-\(UUID().uuidString)")
    private let suite = "MigrationTests-\(UUID().uuidString)"

    private func makeDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: suite))
    }

    @Test("The bag, wishlist and history move into a file, and the key is deleted")
    func shopMoves() throws {
        let defaults = try makeDefaults()
        let old = ShopStore.Snapshot(cart: [CartLine(itemID: "item1", quantity: 2)],
                                     wishlist: ["item2"], recentlyViewed: ["item3"])
        defaults.set(try JSONEncoder().encode(old), forKey: "shopState")

        let store = ShopStore(directory: directory, legacyDefaults: defaults)

        #expect(store.quantity(of: "item1") == 2)
        #expect(store.wishlist == ["item2"])
        #expect(defaults.data(forKey: "shopState") == nil)
        #expect(ShopStore(directory: directory, legacyDefaults: nil).quantity(of: "item1") == 2)
    }

    @Test("The saved profile and pending photos move into files, and the keys are deleted")
    func profileMoves() throws {
        let defaults = try makeDefaults()
        let saved = Profile(id: "user-1", name: "Ada", email: "ada@example.com", avatarPath: nil,
                            firstTime: false, verified: true)
        defaults.set(try JSONEncoder().encode(saved), forKey: "storedProfile")
        let photo = TestPhotos.jpeg()
        defaults.set(photo.base64EncodedString(), forKey: "pendingProfileImage.user-1")

        let store = ProfileStore(service: InMemoryProfileService(), avatars: InMemoryAvatarService(), directory: directory, legacyDefaults: defaults)

        #expect(store.storedProfile == saved)
        #expect(store.pendingPhoto(for: "user-1") == photo)
        #expect(defaults.object(forKey: "storedProfile") == nil)
        #expect(defaults.object(forKey: "pendingProfileImage.user-1") == nil)
    }

    @Test("A profile from the one-key-per-field version moves too")
    func perFieldProfileMoves() throws {
        let defaults = try makeDefaults()
        defaults.set("user-1", forKey: "storedProfileId")
        defaults.set("Ada", forKey: "storedProfileName")
        defaults.set("ada@example.com", forKey: "storedProfileEmail")
        defaults.set(false, forKey: "storedProfileFirstTime")

        let store = ProfileStore(service: InMemoryProfileService(), avatars: InMemoryAvatarService(), directory: directory, legacyDefaults: defaults)

        #expect(store.storedProfile?.name == "Ada")
        #expect(store.storedProfile?.firstTime == false)
        #expect(defaults.object(forKey: "storedProfileId") == nil)
    }

    @Test("Clearing the profile deletes its file")
    func clearingRemovesFile() {
        let store = ProfileStore(service: InMemoryProfileService(), avatars: InMemoryAvatarService(), directory: directory, legacyDefaults: nil)
        store.profile = Profile(id: "user-1", name: "Ada", email: "ada@example.com", avatarPath: "user-1/avatar.jpg",
                                firstTime: false, verified: true)
        #expect(store.storedProfile?.avatarPath == "user-1/avatar.jpg")
        store.clear()
        #expect(store.storedProfile == nil)
        #expect(store.image == nil)
    }

    @Test("A pending photo saved as base64 by the last version still reads back")
    func base64PendingPhotoReads() {
        let photo = TestPhotos.jpeg()
        CodableFile<String>("pending-photo-user-1", in: directory).save(photo.base64EncodedString())
        let store = ProfileStore(service: InMemoryProfileService(), avatars: InMemoryAvatarService(), directory: directory, legacyDefaults: nil)
        #expect(store.pendingPhoto(for: "user-1") == photo)
    }

    @Test("A profile saved by the last version (with an image field) still reads back")
    func oldStoredProfileReads() throws {
        let json = #"{"id":"user-1","name":"Ada","email":"ada@example.com","image":null,"firstTime":false,"verified":true}"#
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(json.utf8).write(to: directory.appending(path: "profile.json"))
        let store = ProfileStore(service: InMemoryProfileService(), avatars: InMemoryAvatarService(), directory: directory, legacyDefaults: nil)
        #expect(store.storedProfile?.name == "Ada")
        #expect(store.storedProfile?.avatarPath == nil)
    }
}
