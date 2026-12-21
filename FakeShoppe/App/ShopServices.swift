//
//  ShopServices.swift
//  FakeShoppe
//

import Foundation
import Observation

/// The services screens' models talk to directly (the account, bag and flash sale have
/// their own stores). Injected once at the app's root; previews and demos get fakes.
@Observable
final class ShopServices {
    @ObservationIgnored let catalog: any CatalogService
    /// Where models keep the last good response, for showing something offline.
    @ObservationIgnored let cacheDirectory: URL

    init(catalog: any CatalogService, cacheDirectory: URL) {
        self.catalog = catalog
        self.cacheDirectory = cacheDirectory
    }
}
