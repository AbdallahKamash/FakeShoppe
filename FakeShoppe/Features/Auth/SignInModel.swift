//
//  SignInModel.swift
//  FakeShoppe
//

import Foundation

/// The password step of signing in. Holds no UI: the screen routes on the outcome.
@MainActor
@Observable
final class SignInModel {
    nonisolated enum Outcome: Equatable, Sendable {
        /// Signed in; `firstTime` users see Welcome before the homepage.
        case signedIn(firstTime: Bool)
        /// The email isn't confirmed yet; a fresh code was sent.
        case mustConfirmEmail
    }

    var password = "" {
        didSet { if state.errorMessage != nil { state = .idle } }
    }
    private(set) var state: ViewState<Outcome> = .idle

    /// Signs in as `email`. An unconfirmed account gets a new code instead.
    /// - Returns: the outcome, or nil if it failed (`state` has the message).
    func signIn(email: String, using auth: AuthCoordinator) async -> Outcome? {
        guard !state.isLoading else { return nil }
        guard !password.isEmpty else {
            state = .failed("Password can't be empty.")
            return nil
        }
        state = .loading
        do {
            let profile = try await auth.signIn(email: email, password: password)
            return finish(.signedIn(firstTime: profile.firstTime))
        } catch AuthFailure.emailNotConfirmed {
            do {
                try await auth.resendConfirmation()
                return finish(.mustConfirmEmail)
            } catch {
                return fail(error)
            }
        } catch {
            return fail(error)
        }
    }

    private func finish(_ outcome: Outcome) -> Outcome {
        state = .loaded(outcome)
        return outcome
    }

    private func fail(_ error: Error) -> Outcome? {
        state = .failed(AuthFailure(error).localizedDescription)
        return nil
    }
}
