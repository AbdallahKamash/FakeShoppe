//
//  Logger+App.swift
//  FakeShoppe
//

import Foundation
import os

nonisolated extension Logger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "FakeShoppe"

    /// Sign-in, sign-up, sessions and profile reads/writes. Shown in Xcode's console
    /// and in Console.app (filter by category "auth").
    static let auth = Logger(subsystem: subsystem, category: "auth")
    /// The signed-in user's profile: loading, saving and the copy kept on the device.
    static let profile = Logger(subsystem: subsystem, category: "profile")
    /// Email links opened by the app.
    static let deepLinks = Logger(subsystem: subsystem, category: "deepLinks")
    /// How long launching takes (`LaunchTime`).
    static let launch = Logger(subsystem: subsystem, category: "launch")
    /// Anything without a feature of its own, such as unexpected errors.
    static let app = Logger(subsystem: subsystem, category: "app")
}
