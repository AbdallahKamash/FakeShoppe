//
//  AuthManagerTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@MainActor
@Suite("AuthManager", .serialized)
struct AuthManagerTests {
    private let auth = InMemoryAuthService()
    private let profiles = InMemoryProfileService()

    private func makeManager() async -> AuthManager {
        let manager = AuthManager(auth: auth, profiles: profiles)
        await manager.startup?.value
        return manager
    }

    private func signedInUser(id: String = "user-1") -> AuthUser {
        AuthUser(id: id, email: "ada@example.com", isEmailConfirmed: true, name: "Ada")
    }

    private func clearDefaults(for manager: AuthManager) {
        manager.clearProfile()
    }

    // MARK: Session

    @Test("A stored session restores the signed-in state")
    func restoresSession() async {
        auth.sessionUser = signedInUser()
        let manager = await makeManager()
        #expect(manager.authState == .authenticated(signedInUser()))
    }

    @Test("Offline at launch keeps the session (unreachable, not invalid)")
    func offlineLaunchIsUnreachable() async {
        auth.sessionUser = signedInUser()
        auth.remoteUserError = URLError(.notConnectedToInternet)
        let manager = await makeManager()
        #expect(await manager.validateStoredSession() == .unreachable)
    }

    @Test("A session the server rejects is invalid")
    func rejectedSessionIsInvalid() async {
        auth.sessionUser = signedInUser()
        auth.remoteUserError = AuthFailure.other("JWT expired")
        let manager = await makeManager()
        #expect(await manager.validateStoredSession() == .invalid)
    }

    @Test("A valid session loads the profile")
    func validSessionLoadsProfile() async {
        let user = signedInUser()
        auth.sessionUser = user
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com",
                                            image: "IMG", firstTime: false, verified: true)
        let manager = await makeManager()
        #expect(await manager.validateStoredSession() == .valid)
        #expect(manager.currentProfile.name == "Ada")
        #expect(manager.currentProfile.image == "IMG")
        clearDefaults(for: manager)
    }

    @Test("A password-recovery event sets pendingPasswordRecovery")
    func passwordRecoveryEvent() async {
        let manager = await makeManager()
        auth.send(AuthEvent(user: signedInUser(), isPasswordRecovery: true))
        for _ in 0..<100 where !manager.pendingPasswordRecovery {
            await Task.yield()
        }
        #expect(manager.pendingPasswordRecovery)
        #expect(manager.authState == .authenticated(signedInUser()))
    }

    // MARK: Sign-up and sign-in

    @Test("Signing up with an email that has an account fails with emailInUse")
    func signUpEmailInUse() async {
        auth.addAccount(email: "ada@example.com", password: "Str0ng!pass")
        let manager = await makeManager()
        await #expect(throws: AuthFailure.emailInUse) {
            try await manager.signUp(email: "ada@example.com", password: "Str0ng!pass", name: "Ada")
        }
    }

    @Test("Wrong credentials surface as wrongCredentials")
    func wrongCredentials() async {
        auth.addAccount(email: "ada@example.com", password: "Str0ng!pass")
        let manager = await makeManager()
        await #expect(throws: AuthFailure.wrongCredentials) {
            try await manager.signIn(email: "ada@example.com", password: "nope")
        }
    }

    @Test("Confirming the email creates the row with the sign-up photo, then forgets the photo")
    func confirmationCreatesRowWithPendingPhoto() async throws {
        let manager = await makeManager()
        let signedIn = try await manager.signUp(email: "new@example.com", password: "Str0ng!pass",
                                                name: "New User", image: "PHOTO")
        #expect(signedIn == false)
        let id = manager.currentProfile.id

        try await manager.confirmEmail(code: auth.confirmationCode)

        let row = try #require(profiles.rows[id])
        #expect(row.image == "PHOTO")
        #expect(row.verified)
        #expect(manager.currentProfile.verified)
        #expect(UserDefaults.standard.string(forKey: "pendingProfileImage.\(id.lowercased())") == nil)
        clearDefaults(for: manager)
    }

    // MARK: Profile updates (findings A and B)

    @Test("Changing the name keeps the photo (finding A)")
    func updateKeepsPhoto() async throws {
        let user = signedInUser()
        auth.sessionUser = user
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com",
                                            image: "IMG", firstTime: true, verified: true)
        let manager = await makeManager()
        try await manager.loadProfile(for: user)

        try await manager.updateProfile(ProfileChanges(name: "Ada Lovelace"))

        #expect(manager.currentProfile.name == "Ada Lovelace")
        #expect(manager.currentProfile.image == "IMG")
        #expect(profiles.rows[user.id]?.image == "IMG")
        clearDefaults(for: manager)
    }

    @Test("Updates send only the changed fields, with real booleans (finding B)")
    func updateSendsTypedJSON() async throws {
        let user = signedInUser()
        auth.sessionUser = user
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com",
                                            image: "IMG", firstTime: true, verified: true)
        let manager = await makeManager()
        try await manager.loadProfile(for: user)

        try await manager.updateProfile(ProfileChanges(firstTime: false))

        let body = try #require(profiles.sentUpdates.last)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json.keys.sorted() == ["firstTime"])
        #expect(json["firstTime"] as? Bool == false)
        #expect(String(data: body, encoding: .utf8) == #"{"firstTime":false}"#)
        clearDefaults(for: manager)
    }

    @Test("A failed update throws and leaves the local profile alone")
    func failedUpdateThrows() async throws {
        let user = signedInUser()
        auth.sessionUser = user
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com",
                                            image: nil, firstTime: true, verified: true)
        let manager = await makeManager()
        try await manager.loadProfile(for: user)
        profiles.nextError = URLError(.timedOut)

        await #expect(throws: URLError.self) {
            try await manager.updateProfile(ProfileChanges(firstTime: false))
        }
        #expect(manager.currentProfile.firstTime)
        clearDefaults(for: manager)
    }
}
