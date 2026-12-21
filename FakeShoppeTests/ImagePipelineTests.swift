//
//  ImagePipelineTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
import UIKit
@testable import FakeShoppe

/// Serves a 1×1 PNG for any request and counts the requests it served.
final class StubImageProtocol: URLProtocol {
    nonisolated(unsafe) static var requestCount = 0
    nonisolated(unsafe) static var statusCode = 200
    private static let lock = NSLock()

    static func reset(statusCode: Int = 200) {
        lock.withLock {
            requestCount = 0
            self.statusCode = statusCode
        }
    }

    static var png: Data {
        UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).pngData { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let status = Self.lock.withLock {
            Self.requestCount += 1
            return Self.statusCode
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: ["Content-Type": "image/png"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Self.png)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

@Suite("ImagePipeline", .serialized)
struct ImagePipelineTests {
    private func makePipeline() -> ImagePipeline {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubImageProtocol.self]
        return ImagePipeline(configuration: configuration)
    }

    @Test("A second request for the same image is served from memory")
    func cachesInMemory() async throws {
        StubImageProtocol.reset()
        let pipeline = makePipeline()
        let url = URL(string: "https://images.test/a.png")!

        _ = try await pipeline.image(for: url)
        _ = try await pipeline.image(for: url)

        #expect(StubImageProtocol.requestCount == 1)
    }

    @Test("Simultaneous requests for one image share a single download")
    func sharesInFlightDownloads() async throws {
        StubImageProtocol.reset()
        let pipeline = makePipeline()
        let url = URL(string: "https://images.test/b.png")!

        async let first = pipeline.image(for: url)
        async let second = pipeline.image(for: url)
        _ = try await (first, second)

        #expect(StubImageProtocol.requestCount == 1)
    }

    @Test("A server error throws instead of returning an image")
    func serverErrorThrows() async {
        StubImageProtocol.reset(statusCode: 404)
        let pipeline = makePipeline()

        await #expect(throws: URLError.self) {
            _ = try await pipeline.image(for: URL(string: "https://images.test/missing.png")!)
        }
    }
}
