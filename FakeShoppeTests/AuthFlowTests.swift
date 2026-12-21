//
//  AuthFlowTests.swift
//  FakeShoppeTests
//

import Foundation
import UIKit
import Testing
@testable import FakeShoppe

@MainActor
@Suite("Session, profile and auth flows", .serialized)
struct AuthFlowTests {
    private let auth = InMemoryAuthService()
    private let profiles = InMemoryProfileService()
    private let avatars = InMemoryAvatarService()
    private let directory = URL.temporaryDirectory.appending(path: "AuthFlowTests-\(UUID().uuidString)")

    /// The stores as the app wires them, with the session's startup finished.
    private func makeStores() async -> (session: SessionStore, profile: ProfileStore, flows: AuthCoordinator) {
        auth.onUserSaved = { [profiles] user in profiles.mirror(user) }
        let session = SessionStore(service: auth)
        let profile = ProfileStore(service: profiles, avatars: avatars, directory: directory, legacyDefaults: nil)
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
        auth.remoteUserError = AuthFailure.sessionEnded
        let (_, _, flows) = await makeStores()
        #expect(await flows.validateStoredSession() == .invalid)
    }

    @Test("A server fault at launch keeps the session")
    func serverFaultIsUnreachable() async {
        auth.sessionUser = signedInUser()
        auth.remoteUserError = AuthFailure.other("Internal server error")
        let (_, _, flows) = await makeStores()
        #expect(await flows.validateStoredSession() == .unreachable)
    }

    @Test("A valid session loads the profile")
    func validSessionLoadsProfile() async {
        let user = signedInUser()
        auth.sessionUser = user
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com", avatarPath: "user-1/avatar.jpg",
                                            image: nil, firstTime: false, verified: true, updatedAt: "v1")
        let (_, profile, flows) = await makeStores()
        _ = try? await avatars.upload(TestPhotos.jpeg(), forUser: user.id)
        #expect(await flows.validateStoredSession() == .valid)
        #expect(profile.profile.name == "Ada")
        #expect(profile.profile.avatarPath == "user-1/avatar.jpg")
        #expect(profile.image != nil)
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

    @Test("Confirming the email uploads the sign-up photo to Storage, then forgets it")
    func confirmationUploadsPendingPhoto() async throws {
        let (_, profile, flows) = await makeStores()
        let photo = TestPhotos.jpeg()
        let signedIn = try await flows.signUp(email: "new@example.com", password: "Str0ng!pass",
                                                name: "New User", photo: photo)
        #expect(signedIn == false)
        let id = profile.profile.id
        // The server made the row at sign-up, unverified and without the photo.
        #expect(profiles.rows[id]?.verified == false)
        #expect(profiles.rows[id]?.image == nil)
        #expect(profiles.rows[id]?.name == "New User")

        try await flows.confirmEmail(code: auth.confirmationCode)

        let row = try #require(profiles.rows[id])
        let path = "\(id.lowercased())/avatar.jpg"
        #expect(row.avatarPath == path)
        #expect(avatars.files[path] == photo)
        #expect(row.verified)
        #expect(profile.profile.verified)
        #expect(profile.image != nil)
        #expect(profile.pendingPhoto(for: id) == nil)
    }

    // MARK: Profile updates (findings A and B)

    @Test("Changing the name keeps the photo (finding A)")
    func updateKeepsPhoto() async throws {
        let user = signedInUser()
        auth.sessionUser = user
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com", avatarPath: "user-1/avatar.jpg",
                                            image: nil, firstTime: true, verified: true, updatedAt: "v1")
        let (_, profile, _) = await makeStores()
        try await profile.load(for: user)

        try await profile.update(ProfileChanges(name: "Ada Lovelace"))

        #expect(profile.profile.name == "Ada Lovelace")
        #expect(profile.profile.avatarPath == "user-1/avatar.jpg")
        #expect(profiles.rows[user.id]?.avatarPath == "user-1/avatar.jpg")
    }

    @Test("Updates send only the changed fields, with real booleans (finding B)")
    func updateSendsTypedJSON() async throws {
        let user = signedInUser()
        auth.sessionUser = user
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com", avatarPath: "user-1/avatar.jpg",
                                            image: nil, firstTime: true, verified: true, updatedAt: "v1")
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
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com", avatarPath: nil,
                                            image: nil, firstTime: true, verified: true, updatedAt: "v1")
        let (_, profile, _) = await makeStores()
        try await profile.load(for: user)
        profiles.nextError = URLError(.timedOut)

        await #expect(throws: URLError.self) {
            try await profile.update(ProfileChanges(firstTime: false))
        }
        #expect(profile.profile.firstTime)
    }

    // MARK: Photos in Storage (finding D)

    @Test("A base64 photo from before Storage moves into the bucket, resized, and the row's copy is cleared")
    func legacyPhotoMoves() async throws {
        let user = signedInUser()
        auth.sessionUser = user
        let big = try #require(TestPhotos.image(width: 2000, height: 1000).jpegData(compressionQuality: 0.9))
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com", avatarPath: nil,
                                            image: big.base64EncodedString(), firstTime: false,
                                            verified: true, updatedAt: "v1")
        let (_, profile, _) = await makeStores()
        try await profile.load(for: user)

        let row = try #require(profiles.rows[user.id])
        #expect(row.avatarPath == "user-1/avatar.jpg")
        #expect(row.image == nil)
        let stored = try #require(avatars.files["user-1/avatar.jpg"].flatMap(UIImage.init(data:)))
        #expect(stored.size == CGSize(width: 512, height: 256))
        #expect(profile.image != nil)
    }

    @Test("A failed move keeps the base64 photo and still shows it")
    func failedLegacyMoveKeepsPhoto() async throws {
        let user = signedInUser()
        auth.sessionUser = user
        let photo = TestPhotos.jpeg()
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com", avatarPath: nil,
                                            image: photo.base64EncodedString(), firstTime: false,
                                            verified: true, updatedAt: "v1")
        avatars.nextError = URLError(.notConnectedToInternet)
        let (_, profile, _) = await makeStores()
        try await profile.load(for: user)

        #expect(profiles.rows[user.id]?.image == photo.base64EncodedString())
        #expect(profiles.rows[user.id]?.avatarPath == nil)
        #expect(profile.image != nil)
    }

    @Test("The photo is downloaded once and cached until the row changes")
    func photoIsCached() async throws {
        let user = signedInUser()
        auth.sessionUser = user
        _ = try await avatars.upload(TestPhotos.jpeg(), forUser: user.id)
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com",
                                            avatarPath: "user-1/avatar.jpg", image: nil, firstTime: false,
                                            verified: true, updatedAt: "v1")
        let (_, profile, _) = await makeStores()
        try await profile.load(for: user)
        await profile.refresh()
        #expect(avatars.downloads == 1)

        profiles.rows[user.id]?.updatedAt = "v2"
        await profile.refresh()
        #expect(avatars.downloads == 2)
    }

    @Test("Removing the photo on the server clears it on the device")
    func removedPhotoClears() async throws {
        let user = signedInUser()
        auth.sessionUser = user
        _ = try await avatars.upload(TestPhotos.jpeg(), forUser: user.id)
        profiles.rows[user.id] = ProfileRow(id: user.id, name: "Ada", email: "ada@example.com",
                                            avatarPath: "user-1/avatar.jpg", image: nil, firstTime: false,
                                            verified: true, updatedAt: "v1")
        let (_, profile, _) = await makeStores()
        try await profile.load(for: user)
        #expect(profile.image != nil)

        profiles.rows[user.id]?.avatarPath = nil
        await profile.refresh()
        #expect(profile.image == nil)
    }

    @Test("Clearing the old photo sends image: null, and nothing else unasked")
    func clearingLegacyImageEncodesNull() throws {
        let body = try JSONEncoder().encode(ProfileChanges(avatarPath: "u/avatar.jpg", clearsLegacyImage: true))
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json.keys.sorted() == ["avatar_path", "image"])
        #expect(json["image"] is NSNull)
        let nameOnly = try JSONEncoder().encode(ProfileChanges(name: "Ada"))
        #expect(String(data: nameOnly, encoding: .utf8) == #"{"name":"Ada"}"#)
    }

    @Test("Removing the photo sends avatar_path: null and forgets it on the device")
    func removePhoto() async throws {
        let directory = URL.temporaryDirectory.appending(path: "RemovePhoto-\(UUID().uuidString)")
        let rows = InMemoryProfileService()
        let avatars = InMemoryAvatarService()
        let store = ProfileStore(service: rows, avatars: avatars, directory: directory, legacyDefaults: nil)
        let user = AuthUser(id: "u1", email: "ada@example.com", isEmailConfirmed: true, name: "Ada")
        rows.mirror(user)
        try await store.load(for: user)
        let jpeg = try #require(AvatarImage.jpegData(from: TestPhotos.image(width: 40, height: 40)))
        try await store.setPhoto(jpeg)
        #expect(store.profile.avatarPath != nil)

        try await store.removePhoto()
        #expect(store.profile.avatarPath == nil)
        #expect(store.image == nil)
        #expect(rows.rows["u1"]?.avatarPath == nil)
        let body = try #require(rows.sentUpdates.last)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json["avatar_path"] is NSNull)
    }

    @Test("Avatars are scaled to fit 512 px and never scaled up")
    func avatarResize() throws {
        let wide = try #require(AvatarImage.jpegData(from: TestPhotos.image(width: 3000, height: 1500)).flatMap(UIImage.init(data:)))
        #expect(wide.size == CGSize(width: 512, height: 256))
        let small = try #require(AvatarImage.jpegData(from: TestPhotos.image(width: 100, height: 80)).flatMap(UIImage.init(data:)))
        #expect(small.size == CGSize(width: 100, height: 80))
    }
}
