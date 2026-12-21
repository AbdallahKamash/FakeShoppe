//
//  ToastType.swift
//  FakeShoppe
//

import SwiftUI

enum ToastType {
    case success, error, info

    var iconName: String {
        switch self {
        case .success: "checkmark.circle.fill"
        case .error: "exclamationmark.octagon.fill"
        case .info: "info.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .success: .success
        case .error: .danger
        case .info: .brand
        }
    }
}
