//
//  DiagnosticsInbox.swift
//  FakeShoppe
//

import Foundation
import MetricKit
import os

/// Keeps the crash and hang reports iOS hands the app after the fact. They stay on the
/// device until the user chooses to send one (Help & About).
nonisolated final class DiagnosticsInbox: NSObject, MXMetricManagerSubscriber, Sendable {
    static let shared = DiagnosticsInbox()
    static let keptReports = 5

    let directory: URL

    init(directory: URL = .applicationSupportDirectory.appending(path: "Diagnostics", directoryHint: .isDirectory)) {
        self.directory = directory
    }

    func start() { MXMetricManager.shared.add(self) }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        for payload in payloads { save(payload.jsonRepresentation(), at: payload.timeStampEnd) }
    }

    func save(_ report: Data, at date: Date) {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try report.write(to: directory.appending(path: "FakeShoppe report \(Int(date.timeIntervalSince1970)).json"), options: .atomic)
            for old in reports.dropFirst(Self.keptReports) { try FileManager.default.removeItem(at: old) }
            Logger.app.notice("Kept a crash or hang report")
        } catch {
            Logger.app.error("Keeping a report failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// Newest first.
    var reports: [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? [])
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
    }
}
