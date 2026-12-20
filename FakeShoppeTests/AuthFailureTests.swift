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
        #expect(AuthFailure(apiError(.invalidCredentials)) == .wrongCredentials)
        #expect(AuthFailure(apiError(.emailNotConfirmed)) == .emailNotConfirmed)
        #expect(AuthFailure(apiError(.userAlreadyExists)) == .emailInUse)
        #expect(AuthFailure(apiError(.emailExists)) == .emailInUse)
        #expect(AuthFailure(apiError(.otpExpired)) == .invalidCode)
        #expect(AuthFailure(apiError(.weakPassword)) == .weakPassword)
        #expect(AuthFailure(apiError(.overEmailSendRateLimit)) == .tooManyRequests)
        #expect(AuthFailure(apiError(.overRequestRateLimit)) == .tooManyRequests)
    }

    @Test("Unknown codes keep the server's message")
    func unknownCodeKeepsMessage() {
        #expect(AuthFailure(apiError(.unknown)) == .other("server text"))
    }

    @Test("An AuthFailure passes through unchanged")
    func passesThrough() {
        #expect(AuthFailure(AuthFailure.emailInUse) == .emailInUse)
    }

    @Test("Wrong email and wrong password get the same message")
    func wrongCredentialsMessage() {
        #expect(AuthFailure.wrongCredentials.localizedDescription == "Incorrect email or password.")
    }
}
