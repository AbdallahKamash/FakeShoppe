//
//  ToReviewView.swift
//  FakeShoppe
//

import SwiftUI

struct ToReviewView: View {
    @Environment(OrderStore.self) private var store
    @Environment(Router.self) private var router
    @State private var reviewing: OrderItem?

    var body: some View {
        Group {
            if store.toReview.isEmpty {
                EmptyStateView(title: String(localized: "Nothing to review"), systemImage: "star",
                               message: String(localized: "Once an order is delivered, you can say what you think of it here."),
                               actionTitle: String(localized: "See Your Orders")) { router.push(.orders) }
            } else {
                List(store.toReview, id: \.self) { line in
                    if let item = line.productId.flatMap(Catalog.item(id:)) {
                        Button { reviewing = line } label: {
                            HStack {
                                ProductRow(item: item, detail: line.variant?.label, price: "")
                                Text("Review").font(.footnote.weight(.semibold)).foregroundStyle(Color.brand)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.surface)
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .background(Color.ground)
        .navigationTitle("To Review")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $reviewing) { ReviewSheet(line: $0) }
    }
}

extension OrderItem: Identifiable {
    var id: OrderLineID { OrderLineID(orderID: orderId, line: line) }
}

struct ReviewSheet: View {
    static let characterLimit = 1000

    let line: OrderItem
    @Environment(OrderStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.toast) private var toast
    @State private var rating = 0
    @State private var text = ""
    @State private var errorText: String?
    @State private var isSending = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    Text(line.name).font(.section)
                    stars
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text("Your review (optional)").font(.subheadline.weight(.medium))
                        TextField("How does it fit? How is the quality?", text: $text, axis: .vertical)
                            .lineLimit(4...10)
                            .padding(Spacing.md)
                            .background(Color.surface, in: RoundedRectangle(Radius.md))
                            .overlay { RoundedRectangle(Radius.md).strokeBorder(Color.fieldOutline) }
                            .onChange(of: text) { _, new in
                                if new.count > Self.characterLimit { text = String(new.prefix(Self.characterLimit)) }
                            }
                        Text("Shown on the product page with your first name.").font(.footnote).foregroundStyle(Color.textSecondary)
                    }
                    if let errorText {
                        FormErrorText(message: errorText)
                    }
                    Button("Post Review", action: send)
                        .buttonStyle(.primary)
                        .isLoading(isSending)
                        .disabled(rating == 0)
                }
                .padding(Spacing.lg)
            }
            .background(Color.ground)
            .navigationTitle("Write a Review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { DiscardButton(title: "Cancel", hasChanges: !text.isEmpty) }
            }
        }
        .interactiveDismissDisabled(isSending || !text.isEmpty)
    }

    private var stars: some View {
        HStack(spacing: 0) {
            ForEach(1...5, id: \.self) { star in
                Button { rating = star } label: {
                    Image(systemName: star <= rating ? "star.fill" : "star")
                        .font(.title)
                        .foregroundStyle(star <= rating ? Color.brand : Color.textSecondary)
                        .frame(minWidth: 48, minHeight: 48)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(star) stars")
                .accessibilityAddTraits(star == rating ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: rating)
    }

    private func send() {
        isSending = true
        errorText = nil
        Task {
            defer { isSending = false }
            do {
                try await store.review(line.id, rating: rating, text: text.trimmingCharacters(in: .whitespacesAndNewlines))
                dismiss()
                toast(String(localized: "Thanks! Your review is on the product page."), type: .success)
            } catch let failure as OrderFailure {
                errorText = failure == .unavailable ? String(localized: "We couldn't post your review. Please try again.") : failure.message
            } catch {
                errorText = AppError(error, log: .app).message
            }
        }
    }
}
