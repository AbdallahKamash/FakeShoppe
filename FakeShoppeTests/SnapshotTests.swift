//
//  SnapshotTests.swift
//  FakeShoppeTests
//

import SwiftUI
import Testing
@testable import FakeShoppe

/// Whole pages drawn at iPhone SE width and compared with the pictures in `Snapshots/`, so an
/// unintended change to a token or a component shows. Photos are off, dates are fixed
/// and the scheme tests in US English.
///
/// After an intended change: delete the pictures that changed, run the tests once (they save
/// new ones and fail), look at them, run again.
@MainActor
@Suite(.serialized)
struct SnapshotTests {
    enum Style: String, CaseIterable { case light, dark, ax5 }

    static let folder = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "Snapshots")

    @Test(arguments: Style.allCases) func gallery(_ style: Style) async throws {
        try await check("gallery", NavigationStack { DesignSystemGalleryView() }, height: 2600, style)
    }

    @Test(arguments: Style.allCases) func bag(_ style: Style) async throws {
        try await check("bag", NavigationStack { CartView() }, height: style == .ax5 ? 2600 : 1200, style)
    }

    @Test(arguments: Style.allCases) func account(_ style: Style) async throws {
        try await check("account", NavigationStack { ProfileView() }, height: style == .ax5 ? 2600 : 1000, style)
    }

    @Test(arguments: Style.allCases) func order(_ style: Style) async throws {
        let order = Self.order
        let events = [OrderEvent(status: .placed, happenedAt: order.placedAt), OrderEvent(status: .packed, happenedAt: order.placedAt + 7200)]
        let page = ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                OrderCard(orderNumber: order.number, status: order.status.title, statusDetail: "Arrives Thursday", items: Array(Catalog.all.prefix(5)))
                OrderTimeline(order: order, events: events)
            }
            .padding(Spacing.lg)
        }
        .background(Color.ground)
        try await check("order", page, height: style == .ax5 ? 1600 : 700, style)
    }

    /// Draws every page for a person to look at: `TEST_RUNNER_REVIEW_SNAPSHOTS=/some/folder`.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["REVIEW_SNAPSHOTS"] != nil), arguments: Style.allCases)
    func review(_ style: Style) async throws {
        let folder = URL(filePath: try #require(ProcessInfo.processInfo.environment["REVIEW_SNAPSHOTS"]))
        let tall: CGFloat = style == .ax5 ? 2600 : 1500
        let item = try #require(Catalog.item(id: "item4"))
        let pages: [(String, AnyView, CGFloat)] = [
            ("shop", AnyView(NavigationStack { ShopView() }), 2600),
            ("search", AnyView(NavigationStack { SearchView() }), tall),
            ("wishlist", AnyView(NavigationStack { WishlistView() }), tall),
            ("product", AnyView(NavigationStack { ProductDetailView(item: item) }), tall),
            ("checkout", AnyView(CheckoutView(name: "Ada Lovelace")), tall),
            ("review", AnyView(CheckoutView(name: "Ada Lovelace", path: [.payment, .review])), tall),
            ("payment", AnyView(CheckoutView(name: "Ada Lovelace", path: [.payment])), tall * 0.6),
            ("editProfile", AnyView(NavigationStack { EditProfileView() }), tall * 0.8),
            ("help", AnyView(NavigationStack { HelpView() }), tall * 0.8),
            ("notifications", AnyView(NavigationStack { NotificationSettingsView() }), tall * 0.6),
            ("addresses", AnyView(NavigationStack { AddressesView() }), 700),
            ("bag", AnyView(NavigationStack { CartView() }), tall),
            ("account", AnyView(NavigationStack { ProfileView() }), tall),
            ("signIn", AnyView(NavigationStack { SignInView() }), tall * 0.6),
            ("createAccount", AnyView(NavigationStack { CreateAccountView() }), tall * 0.6),
            ("start", AnyView(StartView()), 812),
        ]
        for (name, page, height) in pages {
            let image = await draw(page, height: height, style, loadsPhotos: true, settle: .seconds(1))
            try image.pngData()?.write(to: folder.appending(path: "\(name)-\(style.rawValue).png"))
        }
    }

    static let order = Order(id: UUID(), number: "FS-10482", status: .packed, subtotalCents: 9400, shippingCents: 0, discountCents: 0,
                             totalCents: 9400, promoCode: nil, address: nil, placedAt: Date(timeIntervalSince1970: 1_766_400_000),
                             statusChangedAt: Date(timeIntervalSince1970: 1_766_407_200))

    // MARK: Drawing and comparing

    private func check(_ name: String, _ view: some View, height: CGFloat, _ style: Style) async throws {
        let image = await draw(view, height: height, style, loadsPhotos: false, settle: .milliseconds(400))
        let file = Self.folder.appending(path: "\(name)-\(style.rawValue).png")
        guard let saved = UIImage(contentsOfFile: file.path(percentEncoded: false)) else {
            try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
            try image.pngData()?.write(to: file)
            Issue.record("Saved \(file.lastPathComponent). Look at it, then run again.")
            return
        }
        let changed = Self.difference(image, saved)
        if changed > 0.003 {
            let actual = URL.temporaryDirectory.appending(path: "actual-\(file.lastPathComponent)")
            try image.pngData()?.write(to: actual)
            Issue.record("\(name) (\(style.rawValue)) changed in \((changed * 100).formatted(.number.precision(.fractionLength(1)))) % of its pixels: \(actual.path())")
        }
    }

    /// Taller than about 2,700 points, the system draws nothing at all.
    private func draw(_ view: some View, height: CGFloat, _ style: Style, loadsPhotos: Bool, settle: Duration) async -> UIImage {
        let environment = AppEnvironment.inMemory(auth: InMemoryAuthService(sessionUser: DebugLaunch.demoUser),
                                                  promotions: InMemoryPromotionService(saleEnd: nil))
        let account = environment.makeAccountStores()
        await account.session.refresh()
        account.profiles.profile = DebugLaunch.demoProfile
        let shop = environment.makeShopStore()
        DebugLaunch.seed(shop)
        let router = Router()
        router.replaceWith(.homepage)
        let root = view
            .environment(router).environment(account).environment(shop)
            .environment(environment.makeServices()).environment(environment.makeFlashSaleStore()).environment(environment.makeOrderStore())
            .environment(\.loadsPhotos, loadsPhotos)
            // Twelve-hour times, whatever this simulator is set to.
            .environment(\.locale, loadsPhotos ? .current : Locale(identifier: "en_US"))
            .environment(\.timeZone, .gmt)
            .dynamicTypeSize(style == .ax5 ? .accessibility5 : .large)
            .tint(Color.brand)
            .addGlobalToastSupport()
            // A busy Mac would catch an animation at another moment each time.
            .transaction { $0.disablesAnimations = true }
        let frame = CGRect(x: 0, y: 0, width: 375, height: height)
        let window = UIWindow(windowScene: UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first!)
        window.overrideUserInterfaceStyle = style == .dark ? .dark : .light
        window.traitOverrides.preferredContentSizeCategory = style == .ax5 ? .accessibilityExtraExtraExtraLarge : .large
        window.rootViewController = UIHostingController(rootView: root)
        window.frame = frame
        window.isHidden = false
        window.layoutIfNeeded()
        try? await Task.sleep(for: settle)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        func picture() -> UIImage {
            UIGraphicsImageRenderer(size: frame.size, format: format).image { _ in
                window.drawHierarchy(in: frame, afterScreenUpdates: true)
            }
        }
        // Taken once the page stands still; a loading spinner is smaller than the tolerance.
        var image = picture()
        for _ in 0..<10 {
            try? await Task.sleep(for: .milliseconds(200))
            let next = picture()
            let moved = Self.difference(image, next)
            image = next
            if moved < 0.0005 { break }
        }
        window.isHidden = true
        window.rootViewController = nil
        return image
    }

    /// The share of pixels that differ visibly.
    static func difference(_ a: UIImage, _ b: UIImage) -> Double {
        guard let a = pixels(a), let b = pixels(b), a.count == b.count else { return 1 }
        var changed = 0
        for i in stride(from: 0, to: a.count, by: 4)
        where abs(Int(a[i]) - Int(b[i])) > 6 || abs(Int(a[i + 1]) - Int(b[i + 1])) > 6 || abs(Int(a[i + 2]) - Int(b[i + 2])) > 6 {
            changed += 1
        }
        return Double(changed) / Double(a.count / 4)
    }

    private static func pixels(_ image: UIImage) -> [UInt8]? {
        guard let image = image.cgImage else { return nil }
        var data = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let context = CGContext(data: &data, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return context == nil ? nil : data
    }
}
