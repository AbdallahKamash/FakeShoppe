//
//  AuthFailureTests.swift
//  FakeShoppeTests
//

import Foundation
import Supabase
import Testing
@testable import FakeShoppe

@Suite("AuthFailure")
struct AuthFailureTests {
    private func apiError(_ code: ErrorCode) -> AuthError {
        .api(
            message: "server text",
            errorCode: code,
            underlyingData: Data(),
            underlyingResponse: HTTPURLResponse(url: URL(string: "https://example.com")!, statusCode: 400, httpVersion: nil, headerFields: nil)!
        )
    }

    @Test("Supabase error codes map to the messages the screens show")
    func mapsErrorCodes() {
        #expect(AuthFailure(supabase: apiError(.invalidCredentials)) == .wrongCredentials)
        #expect(AuthFailure(supabase: apiError(.emailNotConfirmed)) == .emailNotConfirmed)
        #expect(AuthFailure(supabase: apiError(.userAlreadyExists)) == .emailInUse)
        #expect(AuthFailure(supabase: apiError(.emailExists)) == .emailInUse)
        #expect(AuthFailure(supabase: apiError(.otpExpired)) == .invalidCode)
        #expect(AuthFailure(supabase: apiError(.weakPassword)) == .weakPassword)
        #expect(AuthFailure(supabase: apiError(.overEmailSendRateLimit)) == .tooManyRequests)
        #expect(AuthFailure(supabase: apiError(.overRequestRateLimit)) == .tooManyRequests)
    }

    @Test("Unknown codes keep the server's message")
    func unknownCodeKeepsMessage() {
        #expect(AuthFailure(supabase: apiError(.unknown)) == .other("server text"))
    }

    @Test("An AuthFailure passes through unchanged")
    func passesThrough() {
        #expect(AuthFailure(AuthFailure.emailInUse) == .emailInUse)
    }

    @Test("Wrong email and wrong password get the same message")
    func wrongCredentialsMessage() {
        #expect(AuthFailure.wrongCredentials.localizedDescription == "That email and password don't match. Check them and try again.")
    }
}
