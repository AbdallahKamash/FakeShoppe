//
//  AuthFlowTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Session, profile and auth flows", .serialized)
struct AuthFlowTests {
    private let auth = InMemoryAuthService()
    private let profiles = InMemoryProfileService()
    private let directory = URL.temporaryDirectory.appending(path: "AuthFlowTests-\(UUID().uuidString)")

    /// The stores as the app wires them, with the session's startup finished.
    private func makeStores() async -> (session: SessionStore, profile: ProfileStore, flows: AuthCoordinator) {
        auth.onUserSaved = { [profiles] user in profiles.mirror(user) }
        let session = SessionStore(service: auth)
        let profile = ProfileStore(service: profiles, directory: directory, legacyDefaults: nil)
        await session.startup?.value
        return (session, profile, AuthCoordinator(session: session, profiles: profile))
    }

    private func signedInUser(id: String = "user-1") -> AuthUser {
        AuthUser(id: id, email: "ada@example.com", isEmailConfirmed: true, name: "Ada")
    }

    // MARK: Session

    @Test("A stored session restores the signed-in state")
    func restoresSession() async {
        auth.sessionUser = signedInUser()
        let (session, _, _) = await makeStores()
        #expect(session.authState == .authenticated(signedInUser()))
    }

    @Test("Offline at launch keeps the session (unreachable, not invalid)")
    func offlineLaunchIsUnreachable() async {
        auth.sessionUser = signedInUser()
        auth.remoteUserError = URLError(.notConnectedToInternet)
        let (_, _, flows) = await makeStores()
        #expect(await flows.validateStoredSession() == .unreachable)
    }

    @Test("A session the server rejects is invalid")
    func rejectedSessionIsInvalid() async {
        auth.sessionUser = signedInUser()
        auth.remoteUserError = AuthFailure.other("JWT expired")
        let (_, _, flows) = await makeStores()
        #expect(await flows.validateStoredSession() == .invalid)
    }

    @Test("A valid session loads the profile")
    func validSessionLoadsProfile() async {
        let user = signedInUser()
        auth.sessionUser = user
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com",
                                            image: "IMG", firstTime: false, verified: true)
        let (_, profile, flows) = await makeStores()
        #expect(await flows.validateStoredSession() == .valid)
        #expect(profile.profile.name == "Ada")
        #expect(profile.profile.image == "IMG")
    }

    @Test("A password-recovery event sets pendingPasswordRecovery")
    func passwordRecoveryEvent() async {
        let (session, _, _) = await makeStores()
        auth.send(AuthEvent(user: signedInUser(), isPasswordRecovery: true))
        for _ in 0..<100 where !session.pendingPasswordRecovery {
            await Task.yield()
        }
        #expect(session.pendingPasswordRecovery)
        #expect(session.authState == .authenticated(signedInUser()))
    }

    // MARK: Sign-up and sign-in

    @Test("Signing up with an email that has an account fails with emailInUse")
    func signUpEmailInUse() async {
        auth.addAccount(email: "ada@example.com", password: "Str0ng!pass")
        let (_, _, flows) = await makeStores()
        await #expect(throws: AuthFailure.emailInUse) {
            try await flows.signUp(email: "ada@example.com", password: "Str0ng!pass", name: "Ada")
        }
    }

    @Test("Wrong credentials surface as wrongCredentials")
    func wrongCredentials() async {
        auth.addAccount(email: "ada@example.com", password: "Str0ng!pass")
        let (_, _, flows) = await makeStores()
        await #expect(throws: AuthFailure.wrongCredentials) {
            try await flows.signIn(email: "ada@example.com", password: "nope")
        }
    }

    @Test("Confirming the email saves the sign-up photo to the server's row, then forgets it")
    func confirmationSavesPendingPhoto() async throws {
        let (_, profile, flows) = await makeStores()
        let signedIn = try await flows.signUp(email: "new@example.com", password: "Str0ng!pass",
                                                name: "New User", image: "PHOTO")
        #expect(signedIn == false)
        let id = profile.profile.id
        // The server made the row at sign-up, unverified and without the photo.
        #expect(profiles.rows[id]?.verified == false)
        #expect(profiles.rows[id]?.image == nil)
        #expect(profiles.rows[id]?.name == "New User")

        try await flows.confirmEmail(code: auth.confirmationCode)

        let row = try #require(profiles.rows[id])
        #expect(row.image == "PHOTO")
        #expect(row.verified)
        #expect(profile.profile.verified)
        #expect(profile.pendingImage(for: id) == nil)
    }

    // MARK: Profile updates (findings A and B)

    @Test("Changing the name keeps the photo (finding A)")
    func updateKeepsPhoto() async throws {
        let user = signedInUser()
        auth.sessionUser = user
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com",
                                            image: "IMG", firstTime: true, verified: true)
        let (_, profile, _) = await makeStores()
        try await profile.load(for: user)

        try await profile.update(ProfileChanges(name: "Ada Lovelace"))

        #expect(profile.profile.name == "Ada Lovelace")
        #expect(profile.profile.image == "IMG")
        #expect(profiles.rows[user.id]?.image == "IMG")
    }

    @Test("Updates send only the changed fields, with real booleans (finding B)")
    func updateSendsTypedJSON() async throws {
        let user = signedInUser()
        auth.sessionUser = user
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com",
                                            image: "IMG", firstTime: true, verified: true)
        let (_, profile, _) = await makeStores()
        try await profile.load(for: user)

        try await profile.update(ProfileChanges(firstTime: false))

        let body = try #require(profiles.sentUpdates.last)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json.keys.sorted() == ["firstTime"])
        #expect(json["firstTime"] as? Bool == false)
        #expect(String(data: body, encoding: .utf8) == #"{"firstTime":false}"#)
    }

    @Test("A failed update throws and leaves the local profile alone")
    func failedUpdateThrows() async throws {
        let user = signedInUser()
        auth.sessionUser = user
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com",
                                            image: nil, firstTime: true, verified: true)
        let (_, profile, _) = await makeStores()
        try await profile.load(for: user)
        profiles.nextError = URLError(.timedOut)

        await #expect(throws: URLError.self) {
            try await profile.update(ProfileChanges(firstTime: false))
        }
        #expect(profile.profile.firstTime)
    }
}
