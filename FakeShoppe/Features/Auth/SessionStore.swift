//
//  SessionStore.swift
//  FakeShoppe
//

import Foundation
import os

/// Whether someone is signed in, kept current by the auth listener, plus the
/// account calls that change it. Talks to the backend only through `AuthService`.
@MainActor
@Observable
final class SessionStore {
    var authState: AuthState = .loading
    /// Set when a password-recovery link has signed the user in; the root view
    /// routes to Reset Password and clears it.
    var pendingPasswordRecovery = false

    private let service: any AuthService
    /// Loads the stored session, then starts the listener. Awaited by tests.
    private(set) var startup: Task<Void, Never>?
    /// Keeps the auth listener alive for the lifetime of the store.
    private var listener: Task<Void, Never>?

    init(service: any AuthService) {
        self.service = service
        startup = Task { [weak self] in
            await self?.refresh()
            self?.listen()
        }
    }

    private func listen() {
        listener?.cancel()
        let events = service.events()
        listener = Task { [weak self] in
            for await event in events {
                guard let self, !Task.isCancelled else { return }
                if event.isPasswordRecovery {
                    self.pendingPasswordRecovery = true
                }
                self.authState = event.user.map(AuthState.authenticated) ?? .unauthenticated
            }
        }
    }

    /// The user of the current session, without a network call.
    var currentUser: AuthUser? {
        if case .authenticated(let user) = authState { return user }
        return service.currentUser
    }

    /// Reloads the stored session into `authState` (after launch or an email link).
    func refresh() async {
        authState = await service.currentSessionUser().map(AuthState.authenticated) ?? .unauthenticated
    }

    // MARK: Account calls that sign in

    func signUp(email: String, password: String, name: String) async throws -> SignUpResult {
        let result = try await service.signUp(email: email, password: password, name: name)
        if result.isSignedIn { authState = .authenticated(result.user) }
        return result
    }

    func signIn(email: String, password: String) async throws -> AuthUser {
        let user = try await service.signIn(email: email, password: password)
        authState = .authenticated(user)
        return user
    }

    func verifyEmail(_ email: String, code: String) async throws -> AuthUser {
        let user = try await service.verifyEmail(email, code: code)
        authState = .authenticated(user)
        return user
    }

    func openSession(from url: URL) async throws -> AuthUser {
        let user = try await service.openSession(from: url)
        authState = .authenticated(user)
        return user
    }

    /// Asks the server whether the stored session is still valid.
    /// - Throws: `URLError` when offline; anything else means the session was rejected.
    func remoteUser() async throws -> AuthUser {
        try await service.remoteUser()
    }

    // MARK: Other account calls

    /// Always ends the local session, even if the server call fails (e.g. offline).
    func signOut() async {
        do {
            try await service.signOut()
        } catch {
            Logger.auth.error("Sign-out request failed; clearing the local session anyway: \(error.localizedDescription, privacy: .public)")
        }
        authState = .unauthenticated
    }

    func deleteAccount() async throws {
        try await service.deleteAccount()
    }

    func updatePassword(_ password: String) async throws {
        try await service.updatePassword(password)
    }

    func updateEmail(_ email: String) async throws {
        try await service.updateEmail(email)
    }

    /// Changes the password after checking the current one, so someone holding an
    /// unlocked phone can't take the account.
    /// - Throws: `AuthFailure.wrongCredentials` if `current` is wrong.
    func changePassword(from current: String, to new: String) async throws {
        guard let email = currentUser?.email else { throw AuthFailure.sessionEnded }
        authState = .authenticated(try await service.signIn(email: email, password: current))
        try await service.updatePassword(new)
    }

    func resendConfirmation(to email: String) async throws {
        try await service.resendConfirmation(to: email)
    }

    func sendPasswordReset(to email: String) async throws {
        try await service.sendPasswordReset(to: email)
    }
}
