import SwiftUI

private struct BackgroundNamespaceKey: EnvironmentKey {
    static let defaultValue: Namespace.ID? = nil
}

extension EnvironmentValues {
    var bgNamespace: Namespace.ID? {
        get { self[BackgroundNamespaceKey.self] }
        set { self[BackgroundNamespaceKey.self] = newValue }
    }
}
