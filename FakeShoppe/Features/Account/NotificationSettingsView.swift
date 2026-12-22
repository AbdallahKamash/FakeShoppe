//
//  NotificationSettingsView.swift
//  FakeShoppe
//

import SwiftUI
import UserNotifications

struct NotificationSettingsView: View {
    @Environment(ShopServices.self) private var services
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @Environment(\.toast) private var toast
    @State private var permission: UNAuthorizationStatus?
    @State private var preferences: ViewState<NotificationPreferences> = .loading

    private var isAllowed: Bool { [.authorized, .provisional, .ephemeral].contains(permission) }

    var body: some View {
        Form {
            Group {
                if let permission, !isAllowed {
                    Section {
                        if permission == .notDetermined {
                            Button("Allow Notifications") { Task { await ask() } }
                        } else {
                            Button("Turn On in Settings") {
                                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                            }
                        }
                    } footer: {
                        Text(permission == .notDetermined ? "iOS asks you once. You can change it later."
                             : "Notifications are off for FakeShoppe in iOS Settings, so none of these arrive.")
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                if let value = preferences.value {
                    Section {
                        toggle(String(localized: "Order Updates"), \.orderUpdates, in: value)
                        toggle(String(localized: "Sale Alerts"), \.saleAlerts, in: value)
                        toggle(String(localized: "Back in Stock"), \.backInStock, in: value)
                    } footer: {
                        ListNote("Sale alerts and back-in-stock news are off until you ask for them.")
                    }
                    .disabled(!isAllowed)
                } else if let message = preferences.errorMessage {
                    Section {
                        FormErrorText(message: message)
                        Button("Try Again") { Task { await load() } }
                    }
                } else {
                    ProgressView().frame(maxWidth: .infinity)
                }
            }
            .listRowBackground(Color.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Color.ground)
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        // Coming back from iOS Settings shows what was chosen there.
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            permission = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        }
    }

    private func toggle(_ title: String, _ key: WritableKeyPath<NotificationPreferences, Bool>, in value: NotificationPreferences) -> some View {
        // Off while iOS blocks them, so the switches never promise what can't arrive.
        Toggle(title, isOn: Binding(get: { isAllowed && value[keyPath: key] }, set: { isOn in
            var changed = value
            changed[keyPath: key] = isOn
            save(changed, replacing: value)
        }))
    }

    private func load() async {
        do {
            preferences = .loaded(try await services.account.notificationPreferences())
        } catch {
            preferences = .failed(AppError(error, log: .profile).message)
        }
    }

    private func save(_ changed: NotificationPreferences, replacing old: NotificationPreferences) {
        preferences = .loaded(changed)
        Task {
            do {
                try await services.account.save(changed)
            } catch {
                preferences = .loaded(old)
                toast(AppError(error, log: .profile).message, type: .error)
            }
        }
    }

    private func ask() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
        permission = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }
}
