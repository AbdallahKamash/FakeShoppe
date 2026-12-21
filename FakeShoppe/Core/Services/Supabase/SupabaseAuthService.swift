//
//  SupabaseAuthService.swift
//  FakeShoppe
//

import Foundation
import Supabase

final class SupabaseAuthService: AuthService {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func currentSessionUser() async -> AuthUser? {
        guard let session = try? await client.auth.session, !session.isExpired else { return nil }
        return AuthUser(session.user)
    }

    var currentUser: AuthUser? {
        client.auth.currentUser.map(AuthUser.init)
    }

    func events() -> AsyncStream<AuthEvent> {
        let auth = client.auth
        return AsyncStream { continuation in
            let task = Task {
                for await (event, session) in auth.authStateChanges {
                    let user = session.flatMap { $0.isExpired ? nil : AuthUser($0.user) }
                    continuation.yield(AuthEvent(user: user, isPasswordRecovery: event == .passwordRecovery))
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    func signUp(email: String, password: String, name: String) async throws -> SignUpResult {
        let response = try await mappingAuthErrors {
            try await client.auth.signUp(
                email: email,
                password: password,
                data: ["name": .string(name)],
                redirectTo: DeepLink.signupRedirect
            )
        }
        // With "Confirm email" on, Supabase answers a sign-up for an existing email with a
        // stand-in user that has no identities, instead of an error.
        if response.user.identities?.isEmpty == true {
            throw AuthFailure.emailInUse
        }
        return SignUpResult(user: AuthUser(response.user), isSignedIn: response.session != nil)
    }

    func signIn(email: String, password: String) async throws -> AuthUser {
        try await mappingAuthErrors {
            AuthUser(try await client.auth.signIn(email: email, password: password).user)
        }
    }

    func verifyEmail(_ email: String, code: String) async throws -> AuthUser {
        // `.email` is Supabase's type for emailed codes; for an unconfirmed user it confirms the sign-up.
        try await mappingAuthErrors {
            AuthUser(try await client.auth.verifyOTP(email: email, token: code, type: .email).user)
        }
    }

    /// Runs a Supabase auth call, turning its auth errors into `AuthFailure`. Anything
    /// else, like a `URLError` when offline, passes through so callers can tell it apart.
    private func mappingAuthErrors<T>(_ operation: () async throws -> T) async throws -> T {
        do {
            return try await operation()
        } catch let error as AuthError {
            throw AuthFailure(supabase: error)
        }
    }

    func remoteUser() async throws -> AuthUser {
        // Only a session the server refuses becomes `sessionEnded`. Everything else
        // (offline, a server fault, a bad response) passes through, so callers keep the session.
        do {
            return AuthUser(try await client.auth.user())
        } catch let error as AuthError where Self.endsSession(error) {
            throw AuthFailure.sessionEnded
        }
    }

    /// Whether `error` means the stored session is no longer accepted.
    private static func endsSession(_ error: AuthError) -> Bool {
        let codes: [ErrorCode] = [.sessionNotFound, .userNotFound, .userBanned, .badJWT, .invalidJWT, .noAuthorization]
        if codes.contains(error.errorCode) { return true }
        if case .api(_, _, _, let response) = error { return [401, 403].contains(response.statusCode) }
        return false
    }

    func openSession(from url: URL) async throws -> AuthUser {
        AuthUser(try await client.auth.session(from: url).user)
    }

    func signOut() async throws {
        try await client.auth.signOut()
    }

    func updatePassword(_ password: String) async throws {
        try await mappingAuthErrors {
            _ = try await client.auth.update(user: UserAttributes(password: password))
        }
    }

    func updateEmail(_ email: String) async throws {
        try await mappingAuthErrors {
            _ = try await client.auth.update(user: UserAttributes(email: email), redirectTo: DeepLink.signupRedirect)
        }
    }

    func resendConfirmation(to email: String) async throws {
        try await mappingAuthErrors {
            try await client.auth.resend(email: email, type: .signup, emailRedirectTo: DeepLink.signupRedirect)
        }
    }

    func sendPasswordReset(to email: String) async throws {
        try await mappingAuthErrors {
            try await client.auth.resetPasswordForEmail(email, redirectTo: DeepLink.recoveryRedirect)
        }
    }

    /// Needs the `delete_user` database function from `supabase/migrations/20261220225906_create_delete_user_function.sql`;
    /// until it exists the call throws and nothing is deleted.
    func deleteAccount() async throws {
        try await client.rpc("delete_user").execute()
    }
}
