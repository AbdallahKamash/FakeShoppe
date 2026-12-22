//
//  DeleteAccountSheet.swift
//  FakeShoppe
//

import SwiftUI

struct DeleteAccountSheet: View {
    /// What has to be typed, so an account can't be deleted by a stray tap.
    static let confirmation = "DELETE"

    @Environment(AuthCoordinator.self) private var auth
    @Environment(ShopStore.self) private var shop
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @Environment(\.toast) private var toast
    @State private var model = SettingsModel()
    @State private var text = ""
    @FocusState private var focus: Bool?

    private var isConfirmed: Bool {
        text.trimmingCharacters(in: .whitespaces).uppercased() == Self.confirmation
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    Text("This can't be undone.").font(.section)
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        fact("trash", String(localized: "Your profile, photo, addresses, bag and wishlist are deleted."))
                        fact("shippingbox", String(localized: "Your orders are kept for the shop's records, without your name or address."))
                        fact("star", String(localized: "Your reviews stay, without your name."))
                    }
                    FormField(label: "Type \(Self.confirmation) to confirm", text: $text, error: .constant(""), focus: $focus, field: true)
                    if let message = model.state.errorMessage {
                        FormErrorText(message: message)
                    }
                    Button("Delete My Account", action: delete)
                        .buttonStyle(.destructive)
                        .isLoading(model.state.isLoading)
                        .disabled(!isConfirmed)
                }
                .padding(Spacing.lg)
            }
            .background(Color.ground)
            .navigationTitle("Delete Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", role: .cancel) { dismiss() } }
            }
        }
        .interactiveDismissDisabled(model.state.isLoading)
    }

    private func fact(_ symbol: String, _ text: String) -> some View {
        Label { Text(text) } icon: { Image(systemName: symbol).foregroundStyle(Color.textSecondary) }
            .font(.callout)
    }

    private func delete() {
        focus = nil
        Task {
            guard await model.deleteAccount(auth: auth, shop: shop) else { return }
            dismiss()
            router.replaceWith(.start)
            toast(String(localized: "Your account was deleted."), type: .success)
        }
    }
}
