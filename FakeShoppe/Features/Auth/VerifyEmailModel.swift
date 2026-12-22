//
//  VerifyEmailModel.swift
//  FakeShoppe
//

import Foundation

/// Confirming the email with the emailed code, and sending a new one.
/// The resend countdown is timing for the screen, so it stays in the view.
@MainActor
@Observable
final class VerifyEmailModel {
    /// Supabase's default code length. If you change "Email OTP Length" in Supabase, change this too.
    static let codeLength = 6

    /// The code so far: digits only, at most `codeLength`.
    var code = "" {
        didSet {
            // Tapping back into the field writes the same text again; the error must stay.
            guard code != oldValue else { return }
            let digits = String(code.filter(\.isNumber).prefix(Self.codeLength))
            if digits != code { code = digits }
            if confirmation.errorMessage != nil { confirmation = .idle }
        }
    }
    /// Confirming the code; loaded with whether this is the user's first time.
    private(set) var confirmation: ViewState<Bool> = .idle
    /// Sending a new code.
    private(set) var resend: ViewState<Void> = .idle

    var isWorking: Bool { confirmation.isLoading || resend.isLoading }
    var canSubmit: Bool { code.count == Self.codeLength && !isWorking }

    /// - Returns: whether the user is new (Welcome) or not (homepage), or nil if it failed.
    func confirm(using auth: AuthCoordinator) async -> Bool? {
        guard canSubmit else { return nil }
        confirmation = .loading
        do {
            let profile = try await auth.confirmEmail(code: code)
            confirmation = .loaded(profile.firstTime)
            return profile.firstTime
        } catch {
            // A wrong code leaves empty boxes, ready for the right one. After a lost connection
            // the code may be fine, so it stays for another try.
            if case AuthFailure.invalidCode = error { code = "" }
            confirmation = .failed(AppError(error, log: .auth).message)
            return nil
        }
    }

    /// Sends a new code and clears the old one.
    /// - Returns: whether it was sent.
    func resendCode(using auth: AuthCoordinator) async -> Bool {
        guard !isWorking else { return false }
        resend = .loading
        do {
            try await auth.resendConfirmation()
            code = ""
            confirmation = .idle
            resend = .loaded(())
            return true
        } catch {
            resend = .failed(AppError(error, log: .auth).message)
            return false
        }
    }
}
