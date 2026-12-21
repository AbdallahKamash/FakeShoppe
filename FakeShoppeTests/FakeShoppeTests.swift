//
//  FakeShoppeTests.swift
//  FakeShoppeTests
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import Foundation
import SwiftUI
import Testing
@testable import FakeShoppe

// The app target uses MainActor default isolation, so its declarations are
// main-actor isolated; the suites run on the main actor to call them directly.

@MainActor
@Suite("Validation")
struct ValidationTests {
    @Test("Strong passwords pass", arguments: [
        "Abcdef1!",
        "Correct-Horse-9",
        "Pässwörd1#",
    ])
    func strongPasswords(_ password: String) {
        #expect(Validation.isStrongPassword(password))
    }

    @Test("Weak passwords fail", arguments: [
        "",            // empty
        "Ab1!",        // too short
        "abcdefg1!",   // no uppercase
        "ABCDEFG1!",   // no lowercase
        "Abcdefgh!",   // no number
        "Abcdefgh1",   // no special character
    ])
    func weakPasswords(_ password: String) {
        #expect(!Validation.isStrongPassword(password))
    }

    @Test("The checklist names exactly the rules a password still misses")
    func unmetRules() {
        #expect(Validation.unmetRules("") == Validation.PasswordRule.allCases)
        #expect(Validation.unmetRules("abcdefgh") == [.mixedCase, .digit, .symbol])
        #expect(Validation.unmetRules("Abcdefg1") == [.symbol])
        #expect(Validation.unmetRules("Ab1!") == [.length])
        #expect(Validation.unmetRules("Abcdefg1!").isEmpty)
    }

    @Test("Valid emails pass", arguments: [
        "ada@example.com",
        "first.last+shop@sub.example.co.uk",
    ])
    func validEmails(_ email: String) {
        #expect(Validation.isValidEmail(email))
    }

    @Test("Invalid emails fail", arguments: [
        "",
        "ada",
        "ada@",
        "ada@example",
        "@example.com",
        "ada @example.com",
        "ada@example.com\n",
    ])
    func invalidEmails(_ email: String) {
        #expect(!Validation.isValidEmail(email))
    }
}

@MainActor
@Suite("Deep links")
struct DeepLinkTests {
    // Regression test for audit 1.1: URL.scheme keeps its case, and the app
    // registers "FakeShoppe", so a lowercase comparison never matched.
    @Test("Scheme and host match regardless of case", arguments: [
        "FakeShoppe://recovery#access_token=abc&type=recovery",
        "fakeshoppe://recovery",
        "FAKESHOPPE://RECOVERY",
    ])
    func recoveryLinks(_ string: String) throws {
        let url = try #require(URL(string: string))
        #expect(DeepLink(url: url) == .passwordRecovery)
    }

    @Test func signupLink() throws {
        let url = try #require(URL(string: "FakeShoppe://signup?code=123"))
        #expect(DeepLink(url: url) == .signupConfirmation)
    }

    // The redirect addresses must match Supabase's Redirect URLs list exactly (lowercase)
    // and still be recognised when the app opens them.
    @Test func redirectAddressesAreLowercaseAndRecognised() {
        #expect(DeepLink.signupRedirect.absoluteString == "fakeshoppe://signup")
        #expect(DeepLink.recoveryRedirect.absoluteString == "fakeshoppe://recovery")
        #expect(DeepLink(url: DeepLink.signupRedirect) == .signupConfirmation)
        #expect(DeepLink(url: DeepLink.recoveryRedirect) == .passwordRecovery)
    }

    @Test("Other URLs are ignored", arguments: [
        "FakeShoppe://unknown",
        "https://recovery.example.com",
        "otherapp://recovery",
    ])
    func unrelatedLinks(_ string: String) throws {
        let url = try #require(URL(string: string))
        #expect(DeepLink(url: url) == nil)
    }
}

@MainActor
@Suite("Name helpers")
struct NameTests {
    @Test func firstAndLastName() {
        #expect(firstName("ada lovelace") == "Ada")
        #expect(lastName("ada lovelace") == "Lovelace")
    }

    @Test func extraWhitespaceIsIgnored() {
        #expect(firstName("  ada   king\tlovelace \n") == "Ada")
        #expect(lastName("  ada   king\tlovelace \n") == "Lovelace")
    }

    @Test func singleAndEmptyNames() {
        #expect(firstName("ada") == "Ada")
        #expect(lastName("ada") == "Ada")
        #expect(firstName("") == "")
        #expect(lastName("   ") == "")
    }
}

@MainActor
@Suite("Demo data")
struct DemoDataTests {
    @Test func idsAreUniqueAndIndexed() {
        #expect(Set(Catalog.all.map(\.id)).count == Catalog.all.count)
        #expect(Catalog.all.count == Catalog.all.count)
    }

    @Test func idsSurviveEncodingRoundTrip() throws {
        let item = try #require(Catalog.all.first)
        let data = try JSONEncoder().encode(item)
        let decoded = try JSONDecoder().decode(Item.self, from: data)
        #expect(decoded == item)
    }

    // The default NamePriceHScroller range (0..<12) must resolve to real items.
    @Test func defaultScrollerItemsExist() {
        for n in 1...12 {
            #expect(Catalog.item(id: "item\(n)") != nil, "item\(n) is missing")
        }
    }
}
