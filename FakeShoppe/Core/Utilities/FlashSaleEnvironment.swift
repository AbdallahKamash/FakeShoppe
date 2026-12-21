//
//  FlashSaleEnvironment.swift
//  FakeShoppe
//

import SwiftUI

extension EnvironmentValues {
    /// When the flash sale ends, set at the app's root from `FlashSaleStore`.
    /// nil (previews, or not loaded yet) makes `CTimer` count to the next hour.
    @Entry var flashSaleEnd: Date? = nil
}
