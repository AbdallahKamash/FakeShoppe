//
//  SessionCheck.swift
//  FakeShoppe
//

import SwiftUI

/// The result of checking a stored session with the server at launch.
nonisolated enum SessionCheck: Equatable, Sendable {
    case valid
    /// The server rejected it (signed out elsewhere, or the account was deleted).
    case invalid
    /// No usable answer (offline, timeout, server fault): keep the session and the cached profile.
    case unreachable
}
