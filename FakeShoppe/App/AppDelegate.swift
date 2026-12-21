//
//  AppDelegate.swift
//  FakeShoppe
//

import UIKit
import UserNotifications
import os

/// The few things iOS only tells an app delegate: the push address and tapped notifications.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        DiagnosticsInbox.shared.start()
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Task { await PushRegistration.shared.received(deviceToken) }
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: any Error) {
        Logger.app.notice("No push notifications: \(error.localizedDescription, privacy: .public)")
    }

    /// The link in a notification, which opens its order.
    nonisolated static func link(in userInfo: [AnyHashable: Any]) -> URL? {
        (userInfo["link"] as? String).flatMap(URL.init(string:))
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard let link = Self.link(in: response.notification.request.content.userInfo) else { return }
        await LinkInbox.shared.deliver(link)
    }

    /// Also shown while the app is open.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
