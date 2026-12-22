//
//  LaunchTime.swift
//  FakeShoppe
//

import Foundation
import os

/// How long the app takes from its process starting to a screen that answers to touch, written
/// to the log once per launch:
/// `log stream --predicate 'category == "launch"'` (target: under a second, step 1.14).
enum LaunchTime {
    private static var isMeasured = false

    /// Call when the first screen that can be used appears.
    static func firstScreenAppeared() {
        guard !isMeasured else { return }
        isMeasured = true
        // The next turn of the main loop is when touches are handled again, after the first frame.
        DispatchQueue.main.async {
            guard let start = processStart else { return }
            let milliseconds = Int(Date.now.timeIntervalSince(start) * 1000)
            Logger.launch.notice("First screen ready after \(milliseconds, privacy: .public) ms")
        }
    }

    /// When the system started this process.
    private static var processStart: Date? {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var name = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        guard sysctl(&name, UInt32(name.count), &info, &size, nil, 0) == 0 else { return nil }
        let start = info.kp_proc.p_starttime
        return Date(timeIntervalSince1970: Double(start.tv_sec) + Double(start.tv_usec) / 1_000_000)
    }
}
