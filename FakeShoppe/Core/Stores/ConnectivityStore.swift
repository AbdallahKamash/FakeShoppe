//
//  ConnectivityStore.swift
//  FakeShoppe
//

import Network
import Observation

/// Something that reports whether the device can reach the network.
///
/// The store takes one of these rather than an `NWPathMonitor` directly, so tests
/// can switch between online and offline without touching the real network.
protocol ConnectivitySource: AnyObject {
    /// Starts reporting. `onChange` is called on the main thread with `true` when
    /// online and `false` when offline, once at start and again on every change.
    func start(_ onChange: @escaping @MainActor (Bool) -> Void)
    /// Stops reporting; `onChange` is not called again.
    func cancel()
}

/// Whether the app is online, for the offline banner.
@Observable
final class ConnectivityStore {
    /// Online until the first report arrives, so the banner doesn't flash at launch
    /// while `NWPathMonitor` takes its first look.
    private(set) var isOnline = true

    @ObservationIgnored private let source: any ConnectivitySource
    @ObservationIgnored private var isRunning = false

    init(source: any ConnectivitySource) {
        self.source = source
    }

    /// The store for this launch: the real network, or always offline with the
    /// Debug launch argument `-DebugOffline YES` (to check the banner without
    /// turning on airplane mode).
    static func forLaunch() -> ConnectivityStore {
        ConnectivityStore(source: DebugLaunch.forcesOffline ? OfflineConnectivitySource() : NetworkPathSource())
    }

    /// Starts listening. Calling it again while running does nothing.
    func start() {
        guard !isRunning else { return }
        isRunning = true
        source.start { [weak self] online in
            self?.update(online)
        }
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        source.cancel()
    }

    private func update(_ online: Bool) {
        // The monitor repeats the same status when other path details change
        // (switching Wi-Fi networks, say); only a real change should touch the view.
        guard isRunning, online != isOnline else { return }
        isOnline = online
    }
}

/// The real network, through `NWPathMonitor`.
final class NetworkPathSource: ConnectivitySource {
    private var monitor: NWPathMonitor?

    func start(_ onChange: @escaping @MainActor (Bool) -> Void) {
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { path in
            // Safe: the monitor runs on the main queue (below), so this is the main actor.
            MainActor.assumeIsolated {
                onChange(path.status == .satisfied)
            }
        }
        // On the main queue so the store can be updated directly, with no hop that
        // could reorder offline/online reports. Path changes are rare, so the main
        // queue costs nothing noticeable.
        monitor.start(queue: .main)
        self.monitor = monitor
    }

    func cancel() {
        monitor?.cancel()
        monitor = nil
    }
}

/// Always offline: the `-DebugOffline` launch, for checking the banner.
final class OfflineConnectivitySource: ConnectivitySource {
    func start(_ onChange: @escaping @MainActor (Bool) -> Void) {
        onChange(false)
    }

    func cancel() {}
}
