//
//  BackgroundRefresh.swift
//  FakeShoppe
//

import BackgroundTasks
import os

nonisolated enum BackgroundRefresh {
    static let id = "com.kamash.FakeShoppe.refresh"

    /// Asks for a refresh in about four hours; iOS decides when it really runs.
    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: id)
        request.earliestBeginDate = .now.addingTimeInterval(4 * 3600)
        do { try BGTaskScheduler.shared.submit(request) } catch {
            // Always so in the simulator, which has no background refresh.
            Logger.app.notice("No background refresh: \(String(describing: error), privacy: .public)")
        }
    }
}
