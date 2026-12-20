//
//  Logger+App.swift
//  FakeShoppe
//

import Foundation
import os

extension Logger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "FakeShoppe"

    /// Sign-in, sign-up, sessions and profile reads/writes. Shown in Xcode's console
    /// and in Console.app (filter by category "auth").
    static let auth = Logger(subsystem: subsystem, category: "auth")
}
