//
//  PushRegistration.swift
//  FakeShoppe
//

import UIKit
import UserNotifications
import os

/// Ties this phone to the signed-in account for order notifications, and unties it on
/// sign-out. Without the push entitlement (it needs a paid Apple Developer membership)
/// iOS refuses to register, and nothing else changes.
final class PushRegistration {
    static let shared = PushRegistration()

    private var token: String?
    private var isSignedIn = false
    private weak var service: (any AccountService)?

    /// Call when someone is signed in and whenever the app comes to the front, since the
    /// permission may have changed in Settings.
    func start(with service: any AccountService) async {
        self.service = service
        isSignedIn = true
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        guard isSignedIn, [.authorized, .provisional, .ephemeral].contains(status) else { return }
        UIApplication.shared.registerForRemoteNotifications()
    }

    /// iOS gave this phone's address. It can change, so it is sent on every launch.
    func received(_ data: Data) async {
        let token = data.map { String(format: "%02x", $0) }.joined()
        self.token = token
        guard isSignedIn, let service else { return }
        do {
            try await service.registerDevice(token: token, isSandbox: Self.isSandbox)
        } catch {
            Logger.app.error("Registering for notifications failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// Before signing out, while the server still knows who asks. Offline, turning the
    /// address off on this phone is enough: Apple then refuses it and the server forgets it.
    func stop(patience: Duration = .seconds(3)) async {
        isSignedIn = false
        UIApplication.shared.unregisterForRemoteNotifications()
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        guard let token, let service else { return }
        self.token = nil
        let request = Task { try? await service.unregisterDevice(token: token) }
        let limit = Task {
            try? await Task.sleep(for: patience)
            request.cancel()
        }
        _ = await request.value
        limit.cancel()
    }

    private static var isSandbox: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }
}
