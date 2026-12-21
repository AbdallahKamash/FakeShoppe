//
//  InMemoryAuthService.swift
//  FakeShoppe
//

import Foundation

/// An `AuthService` that keeps accounts in memory, for previews, demo launches and tests.
/// Never touches the network.
final class InMemoryAuthService: AuthService {
    struct Account {
        var password: String
        var user: AuthUser
    }

    private(set) var accounts: [String: Account] = [:]
    /// The user of the current session, if any.
    var sessionUser: AuthUser?
    /// The code `verifyEmail` accepts.
    var confirmationCode = "123456"
    /// When true, a new account has no session until its email is confirmed.
    var requiresEmailConfirmation = true
    /// Thrown by `remoteUser()` when set, e.g. `URLError(.notConnectedToInternet)`.
    var remoteUserError: Error?
    /// The user an email link signs in, or nil for an invalid link.
    var linkUser: AuthUser?
    /// Thrown once by the next resend, reset, password update or delete call.
    var nextError: Error?
    /// Called whenever an account is created or changes, as the database triggers on
    /// `auth.users` run on the server. `AppEnvironment.inMemory` points it at the fake
    /// profiles, so they get their rows the way the real ones do.
    var onUserSaved: ((AuthUser) -> Void)?

    private(set) var passwordResetsSent: [String] = []
    private(set) var confirmationsResent: [String] = []
    private(set) var emailChangesSent: [String] = []
    private(set) var isAccountDeleted = false
    private var listeners: [AsyncStream<AuthEvent>.Continuation] = []

    init(sessionUser: AuthUser? = nil) {
        self.sessionUser = sessionUser
    }

    /// Adds a confirmed account, e.g. to sign in to in a test.
    func addAccount(email: String, password: String, name: String = "Test User", confirmed: Bool = true) {
        let user = AuthUser(id: UUID().uuidString, email: email, isEmailConfirmed: confirmed, name: name)
        accounts[email] = Account(password: password, user: user)
        onUserSaved?(user)
    }

    /// Delivers `event` to every listener, as the backend's auth listener would.
    func send(_ event: AuthEvent) {
        listeners.forEach { $0.yield(event) }
    }

    // MARK: AuthService

    func currentSessionUser() async -> AuthUser? { sessionUser }

    var currentUser: AuthUser? { sessionUser }

    func events() -> AsyncStream<AuthEvent> {
        let (stream, continuation) = AsyncStream<AuthEvent>.makeStream()
        listeners.append(continuation)
        return stream
    }

    func signUp(email: String, password: String, name: String) async throws -> SignUpResult {
        try failIfAsked()
        guard accounts[email] == nil else { throw AuthFailure.emailInUse }
        guard Validation.isStrongPassword(password) else { throw AuthFailure.weakPassword }
        let user = AuthUser(id: UUID().uuidString, email: email,
                            isEmailConfirmed: !requiresEmailConfirmation, name: name)
        accounts[email] = Account(password: password, user: user)
        onUserSaved?(user)
        if !requiresEmailConfirmation { sessionUser = user }
        return SignUpResult(user: user, isSignedIn: !requiresEmailConfirmation)
    }

    func signIn(email: String, password: String) async throws -> AuthUser {
        guard let account = accounts[email], account.password == password else {
            throw AuthFailure.wrongCredentials
        }
        guard account.user.isEmailConfirmed else { throw AuthFailure.emailNotConfirmed }
        // Checked last, so a planned failure meant for a later call (such as the
        // resend after "not confirmed") isn't spent on a sign-in that fails anyway.
        try failIfAsked()
        sessionUser = account.user
        return account.user
    }

    func verifyEmail(_ email: String, code: String) async throws -> AuthUser {
        guard code == confirmationCode, let account = accounts[email] else { throw AuthFailure.invalidCode }
        let user = AuthUser(id: account.user.id, email: email, isEmailConfirmed: true, name: account.user.name)
        accounts[email]?.user = user
        onUserSaved?(user)
        sessionUser = user
        return user
    }

    func remoteUser() async throws -> AuthUser {
        if let remoteUserError { throw remoteUserError }
        guard let sessionUser else { throw AuthFailure.sessionEnded }
        return sessionUser
    }

    func openSession(from url: URL) async throws -> AuthUser {
        guard let linkUser else { throw AuthFailure.other("Invalid link.") }
        onUserSaved?(linkUser)
        sessionUser = linkUser
        return linkUser
    }

    func signOut() async throws {
        sessionUser = nil
    }

    /// Throws `nextError` once, if set.
    private func failIfAsked() throws {
        if let error = nextError {
            nextError = nil
            throw error
        }
    }

    func updatePassword(_ password: String) async throws {
        try failIfAsked()
        guard let email = sessionUser?.email else { throw AuthFailure.other("No session.") }
        accounts[email]?.password = password
    }

    func updateEmail(_ email: String) async throws {
        try failIfAsked()
        guard accounts[email] == nil else { throw AuthFailure.emailInUse }
        emailChangesSent.append(email)
    }

    func resendConfirmation(to email: String) async throws {
        try failIfAsked()
        confirmationsResent.append(email)
    }

    func sendPasswordReset(to email: String) async throws {
        try failIfAsked()
        passwordResetsSent.append(email)
    }

    func deleteAccount() async throws {
        try failIfAsked()
        if let email = sessionUser?.email { accounts[email] = nil }
        isAccountDeleted = true
    }
}
