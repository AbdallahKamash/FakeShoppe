//
//  CodableFile.swift
//  FakeShoppe
//

import Foundation
import os

/// One `Codable` value saved as a JSON file, by default in Application Support
/// (backed up, hidden from the Files app). Writes are atomic, and the file is
/// protected until the user first unlocks the device after a restart.
///
/// For app data such as the bag or the cached profile. UserDefaults is kept
/// for small preferences.
nonisolated struct CodableFile<Value: Codable>: Sendable {
    let url: URL

    /// - Parameters:
    ///   - name: the file name, without extension.
    ///   - directory: where to keep it; tests pass a temporary folder.
    init(_ name: String, in directory: URL = CodableFile.defaultDirectory) {
        url = directory.appending(path: "\(name).json", directoryHint: .notDirectory)
    }

    /// `Application Support/FakeShoppe`.
    static var defaultDirectory: URL {
        URL.applicationSupportDirectory.appending(path: "FakeShoppe", directoryHint: .isDirectory)
    }

    var exists: Bool {
        FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
    }

    /// The saved value, or nil if there is none or it can't be read.
    func load() -> Value? {
        guard exists else { return nil }
        do {
            return try JSONDecoder().decode(Value.self, from: Data(contentsOf: url))
        } catch {
            Logger.app.error("Couldn't read \(url.lastPathComponent, privacy: .public): \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    func save(_ value: Value) {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try JSONEncoder().encode(value)
                .write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            Logger.app.error("Couldn't save \(url.lastPathComponent, privacy: .public): \(String(describing: error), privacy: .public)")
        }
    }

    func remove() {
        guard exists else { return }
        try? FileManager.default.removeItem(at: url)
    }

    /// Moves a value saved as JSON data in UserDefaults under `key` (the old storage)
    /// into this file, unless the file already exists, then deletes the key.
    func migrate(fromDefaultsKey key: String, in defaults: UserDefaults) {
        guard let data = defaults.data(forKey: key) else { return }
        if !exists, let value = try? JSONDecoder().decode(Value.self, from: data) {
            save(value)
        }
        defaults.removeObject(forKey: key)
    }
}
