//
//  HelpView.swift
//  FakeShoppe
//

import SwiftUI

struct HelpView: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.toast) private var toast
    @State private var report: URL?

    private static let questions: [(String, String)] = [
        ("Is this a real shop?", "No. FakeShoppe is a demo: nothing is sold, charged or shipped."),
        ("Where is my order?", "Open Account, then Orders. A demo order moves from Placed to Delivered in about 15 minutes."),
        ("How do I pay?", "With a test card, such as \(DemoCard.example). Please never enter a real card."),
        ("What does delivery cost?", "Standard is \(Money.text(599)), and free from \(Money.text(DeliveryOption.freeShippingThresholdCents)). Express is \(Money.text(1499)). Pickup is free."),
        ("Can I use a promo code?", "Yes. Try WELCOME10 in your bag for 10% off."),
        ("Can I shop without an account?", "You can browse, save and fill a bag. You only sign in to check out, and your bag comes with you."),
        ("Why don't the photos match the products?", "They are free photos from Unsplash that stand in for products that don't exist."),
    ]

    static var version: String {
        let info = Bundle.main.infoDictionary
        return "\(info?["CFBundleShortVersionString"] as? String ?? "1.0") (\(info?["CFBundleVersion"] as? String ?? "1"))"
    }

    var body: some View {
        List {
            Group {
                Section(heading: "Questions") {
                    ForEach(Self.questions, id: \.0) { question, answer in
                        DisclosureGroup(question) { Text(answer).foregroundStyle(Color.textSecondary) }
                    }
                }
                Section {
                    Button("Contact Us", systemImage: "envelope", action: contact)
                    if let report {
                        ShareLink("Send the Last Problem Report", item: report)
                    }
                }
                Section {
                    NavigationLink("Privacy Policy", value: TabRoute.legal(.privacy))
                    NavigationLink("Terms", value: TabRoute.legal(.terms))
                    NavigationLink("Photo Credits", value: TabRoute.photoCredits)
                    NavigationLink("Open-Source Licenses", value: TabRoute.licenses)
                    LabeledContent("Version", value: Self.version)
                } header: {
                    ListNote("About")
                } footer: {
                    ListNote("Built by Abdallah Kamash as a portfolio project.")
                }
            }
            .listRowBackground(Color.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Color.ground)
        .navigationTitle("Help & About")
        .onAppear { report = DiagnosticsInbox.shared.reports.first }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func contact() {
        guard let url = Support.mailURL(subject: "FakeShoppe \(Self.version)") else { return }
        openURL(url) { accepted in
            if !accepted { toast("Set up Mail to write to us at \(Support.email).") }
        }
    }
}

/// The policies, kept in the app until the shop has a website (step 6.5).
nonisolated enum LegalText: String, Hashable, Codable, Sendable {
    case privacy, terms

    var title: String { self == .privacy ? "Privacy Policy" : "Terms" }

    /// Headings and paragraphs.
    var sections: [(String, String)] {
        switch self {
        case .privacy: [
            ("What we keep", "Your name, email and photo; your addresses; your bag and wishlist; your orders and reviews; and what you want to be notified about. If you allow notifications, also your phone's address for them, until you sign out. It is stored with Supabase, which runs the shop's database."),
            ("What stays on your device", "The products you viewed, what you searched for, the appearance you chose, and reports of crashes, unless you send one."),
            ("Anonymous counts", "We count how many visits reach a product, the bag, checkout and an order. No name, device or product is attached. You can turn this off in Privacy & Data."),
            ("What we never ask for", "Real payment details. Checkout only accepts test card numbers and doesn't save or send them."),
            ("Who else is involved", "Product photos load from Unsplash, and address suggestions come from Apple Maps. Both see that a request was made, not who you are. There are no ads and no tracking."),
            ("Your choices", "In Account, then Privacy & Data, you can download your data or delete your account. Orders and reviews then stay without your name or address."),
        ]
        case .terms: [
            ("A demo", "FakeShoppe is a portfolio project. Products, prices, reviews in the starting catalog and orders are made up. Nothing is sold, charged or delivered."),
            ("Your account", "Keep your password to yourself, and use an email address that is yours."),
            ("Reviews", "Write about the product, politely, and leave out personal details. Reviews are public with your first name."),
            ("No promises", "The demo is offered as it is and may change or stop at any time."),
        ]
        }
    }
}

struct LegalTextView: View {
    let text: LegalText

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                ForEach(text.sections, id: \.0) { heading, body in
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text(heading).font(.section).accessibilityAddTraits(.isHeader)
                        Text(body)
                    }
                }
            }
            .padding(Spacing.lg)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color.ground)
        .navigationTitle(text.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

nonisolated struct SoftwareLicense: Codable, Hashable, Identifiable, Sendable {
    let name: String
    let url: URL
    let text: String
    var id: String { name }

    static let all: [SoftwareLicense] = {
        guard let url = Bundle.main.url(forResource: "licenses", withExtension: "json"), let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([SoftwareLicense].self, from: data)) ?? []
    }()
}

struct LicensesView: View {
    var body: some View {
        List(SoftwareLicense.all) { license in
            DisclosureGroup(license.name) {
                Link("Project page", destination: license.url)
                Text(license.text).font(.footnote).foregroundStyle(Color.textSecondary).textSelection(.enabled)
            }
            .listRowBackground(Color.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Color.ground)
        .navigationTitle("Licenses")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { HelpView() }.previewEnvironment()
}
