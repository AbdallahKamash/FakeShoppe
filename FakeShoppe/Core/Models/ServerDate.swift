//
//  ServerDate.swift
//  FakeShoppe
//

import Foundation

/// Decodes the timestamps Postgres sends ("2026-12-21T09:38:12.767441+00:00"),
/// with or without fractional seconds.
nonisolated enum ServerDate {
    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let text = try decoder.singleValueContainer().decode(String.self)
            if let date = parse(text) { return date }
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "Not a timestamp: \(text)"))
        }
        return decoder
    }

    static func parse(_ text: String) -> Date? {
        if let date = try? Date(text, strategy: .iso8601.year().month().day().time(includingFractionalSeconds: true).timeZone(separator: .colon)) {
            return date
        }
        return try? Date(text, strategy: .iso8601)
    }
}
