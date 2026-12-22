//
//  AppError.swift
//  FakeShoppe
//

import Foundation
import os

/// The one error type screens show. Every message is written for people:
/// raw backend or system text never reaches the UI, and goes to the log instead.
nonisolated enum AppError: Error, Equatable, LocalizedError {
    /// A known auth problem, such as a wrong password, with its own message.
    case auth(AuthFailure)
    /// No connection, or it dropped.
    case offline
    /// The server didn't answer in time.
    case timedOut
    /// Anything we didn't plan for. The details are logged, not shown.
    case unexpected

    /// Classifies `error`. Unplanned errors are logged to `logger` with their details.
    init(_ error: Error, log logger: Logger = .app) {
        switch error {
        case let error as AppError:
            self = error
        case let failure as AuthFailure:
            if case .other(let details) = failure {
                logger.error("Unexpected auth error: \(details, privacy: .private)")
                self = .unexpected
            } else {
                self = .auth(failure)
            }
        case let error as URLError:
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost,
                 .cannotConnectToHost, .dnsLookupFailed, .dataNotAllowed, .internationalRoamingOff:
                self = .offline
            case .timedOut:
                self = .timedOut
            default:
                logger.error("Unexpected network error: \(String(describing: error), privacy: .private)")
                self = .unexpected
            }
        default:
            logger.error("Unexpected error: \(String(describing: error), privacy: .private)")
            self = .unexpected
        }
    }

    var errorDescription: String? {
        switch self {
        case .auth(let failure): failure.errorDescription
        case .offline: String(localized: "You're offline.")
        case .timedOut: String(localized: "That took too long.")
        case .unexpected: String(localized: "Something went wrong on our end.")
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .auth: nil
        case .offline, .timedOut: String(localized: "Check your connection and try again.")
        case .unexpected: String(localized: "Please try again in a moment.")
        }
    }

    /// The full message for a toast or inline error: what happened, then what to do.
    var message: String {
        [errorDescription, recoverySuggestion].compactMap { $0 }.joined(separator: " ")
    }
}
