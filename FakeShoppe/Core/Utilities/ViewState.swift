//
//  ViewState.swift
//  FakeShoppe
//

import Foundation

/// What a screen's model is doing: nothing yet, working, done (with its result) or
/// failed (with a message for the user). Views read it; only models set it.
nonisolated enum ViewState<Value: Sendable>: Sendable {
    case idle
    case loading
    case loaded(Value)
    case failed(String)

    var isLoading: Bool {
        if case .loading = self { return true }
        return false
    }

    /// The message to show the user, if the last attempt failed.
    var errorMessage: String? {
        if case .failed(let message) = self { return message }
        return nil
    }

    var value: Value? {
        if case .loaded(let value) = self { return value }
        return nil
    }
}

nonisolated extension ViewState: Equatable where Value: Equatable {}
