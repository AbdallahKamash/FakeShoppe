//
//  ProfileView.swift
//  FakeShoppe
//

import SwiftUI

/// The Account tab: who is signed in, where their orders are, and everything they can change.
struct ProfileView: View {
    @Environment(ProfileStore.self) private var profiles
    @Environment(SessionStore.self) private var session
    @Environment(OrderStore.self) private var orders
    @Environment(AuthCoordinator.self) private var auth
    @Environment(ShopStore.self) private var shop
    @Environment(Router.self) private var router
    @State private var confirmSignOut = false
    @State private var model = SettingsModel()

    private var isGuest: Bool { session.currentUser == nil }

    var body: some View {
        List {
            if isGuest {
                guestSection.listRowBackground(Color.surface).id(ScrollTop.id)
            } else {
                // The shopper's own corner of the shop, so it wears the shop's colour.
                headerSection.listRowBackground(Color.brandBand).id(ScrollTop.id)
            }
            Group {
                if !isGuest {
                    ordersSection
                    Section(heading: "Account") {
                        row(String(localized: "Addresses"), "house", .addresses)
                        row(String(localized: "Payment"), "creditcard", .payment)
                        row(String(localized: "Notifications"), "bell", .notifications)
                        row(String(localized: "Privacy & Data"), "hand.raised", .settings)
                    }
                }
                Section(heading: "App") {
                    row(String(localized: "Appearance"), "circle.lefthalf.filled", .appearance)
                    row(String(localized: "Help & About"), "questionmark.circle", .help)
                }
                if !isGuest { signOutSection }
            }
            .listRowBackground(Color.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Color.ground)
        .scrollsToTop(on: .profile)
        .refreshable {
            await profiles.refresh()
            await orders.load()
        }
        .navigationTitle("Account")
        .navigationBarTitleDisplayMode(.large)
    }

    private func row(_ title: String, _ symbol: String, _ route: TabRoute) -> some View {
        NavigationLink(value: route) {
            Label { Text(title) } icon: { Image(systemName: symbol).foregroundStyle(Color.brand) }
                .modifier(WordsFirst())
        }
    }

    private var guestSection: some View {
        Section {
            VStack(alignment: .leading, spacing: Spacing.md) {
                Text("You're browsing as a guest").font(.section).accessibilityAddTraits(.isHeader)
                Text("Sign in to check out, follow orders and keep your bag on every device.")
                    .foregroundStyle(Color.textSecondary)
                Button("Sign in") { router.signIn(with: .signIn, returningTo: .profile) }.buttonStyle(.primary)
                Button("Create account") { router.signIn(with: .createAccount, returningTo: .profile) }.buttonStyle(.secondary)
            }
            .padding(.vertical, Spacing.sm)
        }
    }

    private var headerSection: some View {
        Section {
            NavigationLink(value: TabRoute.editProfile) {
                AdaptiveRow(spacing: Spacing.md) {
                    Avatar(size: 72)
                        .accessibilityHidden(true)
                        .overlay { Circle().strokeBorder(Color.onBrand, lineWidth: 3) }
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(profiles.profile.name.isEmpty ? String(localized: "Your account") : profiles.profile.name).font(.hero)
                        Text(profiles.profile.email).font(.footnote).foregroundStyle(Color.onBrandSecondary)
                        Text("Edit profile").font(.footnote.weight(.semibold)).underline()
                    }
                }
                .foregroundStyle(Color.onBrand)
                .padding(.vertical, Spacing.md)
            }
            .navigationLinkIndicatorVisibility(.hidden)
            .accessibilityElement(children: .combine)
        }
    }

    private var ordersSection: some View {
        Section(heading: "Orders") {
            AdaptiveGrid(spacing: Spacing.sm, rowSpacing: Spacing.sm) {
                shortcut(String(localized: "Preparing"), "shippingbox", orders.count(.placed, .packed), .orders)
                shortcut(String(localized: "On the Way"), "truck.box", orders.count(.shipped, .outForDelivery), .orders)
                shortcut(String(localized: "Delivered"), "checkmark.circle", orders.count(.delivered), .orders)
                shortcut(String(localized: "To Review"), "star", orders.toReview.count, .toReview)
            }
            .padding(.vertical, Spacing.xs)
            row(String(localized: "All Orders"), "list.bullet", .orders)
        }
    }

    private func shortcut(_ title: String, _ symbol: String, _ count: Int, _ route: TabRoute) -> some View {
        Button { router.push(route) } label: {
            AdaptiveRow {
                Label(title, systemImage: symbol).font(.footnote.weight(.semibold))
                    .modifier(WordsFirst())
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("\(count)").font(.headline).monospacedDigit()
            }
            .foregroundStyle(count > 0 ? Color.brand : Color.textSecondary)
            .padding(Spacing.md)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(count > 0 ? Color.brandSoft : Color.surfaceSunken, in: RoundedRectangle(Radius.md))
            .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(route == .toReview ? Text("\(count) items") : Text("\(count) orders"))
        .accessibilityAddTraits(.isButton)
    }

    private var signOutSection: some View {
        Section {
            Button("Sign Out") { confirmSignOut = true }
                .disabled(model.state.isLoading)
                .confirmationDialog("Sign out of FakeShoppe?", isPresented: $confirmSignOut, titleVisibility: .visible) {
                    Button("Sign Out", role: .destructive) {
                        Task {
                            await model.signOut(auth: auth, shop: shop)
                            router.replaceWith(.start)
                        }
                    }
                } message: {
                    Text(shop.isSynced ? "Your bag is saved to your account and comes back when you sign in."
                         : "Your latest bag changes haven't reached your account yet and will be lost. Connect to the internet first to keep them.")
                }
        }
    }
}

#Preview {
    NavigationStack { ProfileView() }.previewEnvironment()
}
