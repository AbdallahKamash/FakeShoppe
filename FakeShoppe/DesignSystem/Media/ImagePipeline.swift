//
//  ImagePipeline.swift
//  FakeShoppe
//

import UIKit

/// Loads remote images once and keeps them.
///
/// - Decoded images stay in memory (`NSCache`, evicted under memory pressure).
/// - Downloaded bytes stay on disk in a 100 MB `URLCache`, so a relaunch or a
///   memory eviction doesn't hit the network again.
/// - Two views asking for the same URL at once share one download.
actor ImagePipeline {
    static let shared = ImagePipeline()

    private let session: URLSession
    private let memory = NSCache<NSURL, UIImage>()
    private var inFlight: [URL: Task<UIImage, Error>] = [:]

    init(configuration: URLSessionConfiguration = .default) {
        configuration.urlCache = URLCache(
            memoryCapacity: 20 * 1024 * 1024,
            diskCapacity: 100 * 1024 * 1024,
            directory: URL.cachesDirectory.appending(path: "Images")
        )
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        session = URLSession(configuration: configuration)
        memory.totalCostLimit = 60 * 1024 * 1024
    }

    func image(for url: URL) async throws -> UIImage {
        if let cached = memory.object(forKey: url as NSURL) {
            return cached
        }
        if let running = inFlight[url] {
            return try await running.value
        }

        let task = Task { [session] in
            let (data, response) = try await session.data(from: url)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw URLError(.badServerResponse)
            }
            guard let image = UIImage(data: data) else {
                throw URLError(.cannotDecodeContentData)
            }
            return await image.byPreparingForDisplay() ?? image
        }
        inFlight[url] = task
        defer { inFlight[url] = nil }

        let image = try await task.value
        let cost = Int(image.size.width * image.size.height * image.scale * image.scale * 4)
        memory.setObject(image, forKey: url as NSURL, cost: cost)
        return image
    }
}
