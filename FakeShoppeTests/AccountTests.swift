//
//  AccountTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@Suite("Account")
@MainActor
struct AccountTests {
    private func makeEnvironment() -> (AppEnvironment, InMemoryAuthService, InMemoryAccountService) {
        let auth = InMemoryAuthService()
        auth.requiresEmailConfirmation = false
        auth.addAccount(email: "ada@example.com", password: "Passw0rd!1", name: "Ada Lovelace")
        let account = InMemoryAccountService()
        return (.inMemory(auth: auth, account: account), auth, account)
    }

    @Test("Initials come from the first and last name", arguments: [
        ("Ada Lovelace", "AL"), ("ada", "A"), ("Ada King Lovelace", "AL"), ("", ""), ("  ", ""),
    ])
    func initials(_ name: String, _ expected: String) {
        #expect(Avatar.initials(of: name) == expected)
    }

    @Test("Each profile change is checked, saved, and keeps its own error")
    func editProfile() async throws {
        let (environment, auth, _) = makeEnvironment()
        let stores = environment.makeAccountStores()
        try await stores.coordinator.signIn(email: "ada@example.com", password: "Passw0rd!1")
        let model = EditProfileModel()
        model.start(with: stores.profiles.profile)

        model.name = "  "
        #expect(await !model.saveName(in: stores.profiles))
        #expect(!model.nameError.isEmpty)
        model.name = " Ada King "
        #expect(await model.saveName(in: stores.profiles))
        #expect(stores.profiles.profile.name == "Ada King")

        #expect(await !model.saveEmail(session: stores.session, current: "ada@example.com"))
        model.email = "new@example.com"
        #expect(await model.saveEmail(session: stores.session, current: "ada@example.com"))
        #expect(auth.emailChangesSent == ["new@example.com"])

        model.currentPassword = "wrong"
        model.newPassword = "Newpassw0rd!"
        #expect(await !model.savePassword(session: stores.session))
        #expect(!model.currentPasswordError.isEmpty)
        #expect(auth.accounts["ada@example.com"]?.password == "Passw0rd!1")
        model.currentPassword = "Passw0rd!1"
        #expect(await model.savePassword(session: stores.session))
        #expect(auth.accounts["ada@example.com"]?.password == "Newpassw0rd!")
        #expect(model.currentPassword.isEmpty && model.newPassword.isEmpty)
    }

    @Test("The export has everything and reads back, and never leaves a part out silently")
    func export() async throws {
        let (environment, _, account) = makeEnvironment()
        let stores = environment.makeAccountStores()
        try await stores.coordinator.signIn(email: "ada@example.com", password: "Passw0rd!1")
        let shop = environment.makeShopStore()
        shop.addToCart("item4")
        shop.toggleWishlist("item2")
        account.reviews = [OwnReview(productId: "item4", rating: 5, body: "Good", createdAt: Date(timeIntervalSince1970: 0))]
        let services = environment.makeServices()
        let export = try await AccountExport.make(profile: stores.profiles.profile, shop: shop, services: services, now: Date(timeIntervalSince1970: 60))
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let read = try decoder.decode(AccountExport.self, from: Data(contentsOf: export.write(to: directory)))
        #expect(read == export)
        #expect(read.name == "Ada Lovelace")
        #expect(read.bag.map(\.itemID) == ["item4"])
        #expect(read.reviews.count == 1)

        account.nextError = URLError(.notConnectedToInternet)
        await #expect(throws: URLError.self) {
            _ = try await AccountExport.make(profile: stores.profiles.profile, shop: shop, services: services)
        }
    }

    @Test("Every bundled package has its licence text")
    func licenses() {
        #expect(SoftwareLicense.all.count == 9)
        #expect(SoftwareLicense.all.allSatisfy { !$0.text.isEmpty })
    }

    @Test("Only a missing table or function falls back; real errors don't", arguments: [
        ("PGRST205", true), ("PGRST202", true), ("42501", false), ("PGRST301", false), (nil, false),
    ] as [(String?, Bool)])
    func notDeployed(_ code: String?, _ expected: Bool) {
        #expect(SupabaseAccountService.isNotDeployed(code: code) == expected)
    }

    @Test("Only orders are announced unless asked for")
    func notificationDefaults() {
        #expect(NotificationPreferences() == NotificationPreferences(orderUpdates: true, saleAlerts: false, backInStock: false))
    }
}
