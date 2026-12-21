//
//  AuthService.swift
//  FakeShoppe
//

import Foundation

/// Accounts and sessions. The live implementation is `SupabaseAuthService`;
/// previews and tests use `InMemoryAuthService`.
///
/// Sign-in style calls throw `AuthFailure`. `remoteUser()` lets a network
/// failure through unchanged (a `URLError`), so a launch while offline keeps
/// the stored session instead of signing out.
protocol AuthService: AnyObject {
    /// The stored session's user, or nil if there is none or it has expired.
    func currentSessionUser() async -> AuthUser?
    /// The user of the session held right now, without a network call.
    var currentUser: AuthUser? { get }
    /// Session changes, for as long as the caller keeps iterating.
    func events() -> AsyncStream<AuthEvent>

    /// - Throws: `AuthFailure` (`.emailInUse` when the email already has an account).
    func signUp(email: String, password: String, name: String) async throws -> SignUpResult
    /// - Throws: `AuthFailure`.
    func signIn(email: String, password: String) async throws -> AuthUser
    /// Confirms a sign-up with the emailed code, which also signs in.
    /// - Throws: `AuthFailure` (`.invalidCode` for a wrong or expired code).
    func verifyEmail(_ email: String, code: String) async throws -> AuthUser
    /// Asks the server for the current user, to check a stored session is still valid.
    /// - Throws: `URLError` when the server can't be reached; anything else means the session was rejected.
    func remoteUser() async throws -> AuthUser
    /// Signs in from an email link (confirmation or password recovery).
    func openSession(from url: URL) async throws -> AuthUser
    func signOut() async throws
    func updatePassword(_ password: String) async throws
    /// Asks for a new email. It only changes once the link sent to it is opened.
    func updateEmail(_ email: String) async throws
    func resendConfirmation(to email: String) async throws
    func sendPasswordReset(to email: String) async throws
    /// Permanently deletes the signed-in account (the `delete_user` database function).
    func deleteAccount() async throws
}
