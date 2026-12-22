//
//  PromoCodeSheet.swift
//  FakeShoppe
//

import SwiftUI

struct PromoCodeSheet: View {
    @Environment(ShopStore.self) private var shop
    @Environment(ShopServices.self) private var services
    @Environment(\.dismiss) private var dismiss
    @Environment(\.toast) private var toast

    @State private var code = ""
    @State private var error = ""
    @State private var isChecking = false
    @FocusState private var focus: Bool?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    FormField(label: "Promo code", text: $code, helper: "One code per order.", contentType: .init(rawValue: ""),
                              error: $error, focus: $focus, field: true)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .onSubmit(apply)
                    Button("Apply Code", action: apply)
                        .buttonStyle(.primary)
                        .isLoading(isChecking)
                }
                .padding(Spacing.lg)
            }
            .background(Color.ground)
            .navigationTitle("Have a Code?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", role: .cancel) { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear { focus = true }
        .onChange(of: code) { error = "" }
    }

    private func apply() {
        guard !isChecking else { return }
        guard !code.trimmingCharacters(in: .whitespaces).isEmpty else {
            error = "Enter a code."
            return
        }
        isChecking = true
        Task {
            defer { isChecking = false }
            do {
                let promo = try await services.orders.checkPromoCode(code)
                withMotion(.standard) { shop.promo = promo }
                toast("\(promo.code) takes \(promo.percentOff)% off.", type: .success)
                dismiss()
            } catch let failure as OrderFailure {
                error = failure == .unavailable || failure == .offline
                    ? "We couldn't check the code. Please try again." : failure.message
            } catch {
                self.error = "We couldn't check the code. Please try again."
            }
        }
    }
}
