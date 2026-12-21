//
//  AppErrorTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

@Suite("AppError")
struct AppErrorTests {
    @Test("Lost connections read as offline", arguments: [
        URLError.Code.notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .dataNotAllowed,
    ])
    func offline(_ code: URLError.Code) {
        #expect(AppError(URLError(code)) == .offline)
    }

    @Test func timeout() {
        #expect(AppError(URLError(.timedOut)) == .timedOut)
    }

    @Test("Known auth failures keep their own message")
    func knownAuthFailure() {
        let error = AppError(AuthFailure.wrongCredentials)
        #expect(error == .auth(.wrongCredentials))
        #expect(error.message == "That email and password don't match. Check them and try again.")
    }

    @Test("Raw backend or system text never becomes the message")
    func rawTextIsHidden() {
        struct Weird: Error {}
        for error: Error in [AuthFailure.other("duplicate key value violates unique constraint"),
                             Weird(), URLError(.badServerResponse)] {
            let appError = AppError(error)
            #expect(appError == .unexpected)
            #expect(appError.message == "Something went wrong on our end. Please try again in a moment.")
        }
    }

    @Test("Messages say what happened, then what to do")
    func messageAddsSuggestion() {
        #expect(AppError.offline.message == "You're offline. Check your connection and try again.")
    }

    @Test("An AppError passes through unchanged")
    func passesThrough() {
        #expect(AppError(AppError.timedOut) == .timedOut)
    }
}
