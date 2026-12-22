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
    /// NSCache is safe to use from any thread.
    nonisolated(unsafe) private let memory = NSCache<NSURL, UIImage>()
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

    /// The decoded image if it is in memory, without waiting, so a view that comes back
    /// draws its photo in the first frame.
    nonisolated func cached(_ url: URL, maxPixels: Int? = nil) -> UIImage? {
        memory.object(forKey: Self.key(url, maxPixels) as NSURL)
    }

    /// Only names the decoded copy in memory; the request uses the URL itself.
    private nonisolated static func key(_ url: URL, _ maxPixels: Int?) -> URL {
        maxPixels.map { url.appending(queryItems: [URLQueryItem(name: "decoded", value: "\($0)")]) } ?? url
    }

    /// - Parameter maxPixels: the longest side to decode, for small views; nil keeps the
    ///   photo's own size. Decoding small costs a third of the memory and time.
    func image(for url: URL, maxPixels: Int? = nil) async throws -> UIImage {
        let key = Self.key(url, maxPixels)
        if let cached = memory.object(forKey: key as NSURL) {
            return cached
        }
        if let running = inFlight[key] {
            return try await running.value
        }

        let task = Task { [session] in
            let (data, response) = try await session.data(from: url)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw URLError(.badServerResponse)
            }
            if let maxPixels, let small = await Self.downsample(data, maxPixels: maxPixels) { return small }
            guard let image = UIImage(data: data) else {
                throw URLError(.cannotDecodeContentData)
            }
            return await image.byPreparingForDisplay() ?? image
        }
        inFlight[key] = task
        defer { inFlight[key] = nil }

        let image = try await task.value
        let cost = Int(image.size.width * image.size.height * image.scale * image.scale * 4)
        memory.setObject(image, forKey: key as NSURL, cost: cost)
        return image
    }

    /// Decodes straight to the smaller size, without decoding the full photo first.
    /// Off the actor, so photos that arrive together decode side by side, not in a queue.
    @concurrent
    private static func downsample(_ data: Data, maxPixels: Int) async -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixels,
              ] as CFDictionary) else { return nil }
        return UIImage(cgImage: image)
    }
}
