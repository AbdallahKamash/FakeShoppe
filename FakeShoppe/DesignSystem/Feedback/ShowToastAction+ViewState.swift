//
//  ShowToastAction+ViewState.swift
//  FakeShoppe
//

import SwiftUI

extension ShowToastAction {
    /// Shows `state`'s error, if it failed. Called after an intent returns nil, so
    /// the same error shows again if the user retries and it fails again.
    func failure<Value>(_ state: ViewState<Value>) {
        if let message = state.errorMessage {
            callAsFunction(message, type: .error)
        }
    }
}
