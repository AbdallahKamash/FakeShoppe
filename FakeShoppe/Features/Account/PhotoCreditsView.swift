//
//  PhotoCreditsView.swift
//  FakeShoppe
//

import SwiftUI

/// Credits the photographers whose Unsplash photos stand in for the products.
/// Each row links to the photo's page, as Unsplash's guidelines ask.
struct PhotoCreditsView: View {
    private let credits = CatalogFile.bundled.photoCredits

    var body: some View {
        List {
            Section {
                ForEach(credits, id: \.credit.sourceUrl) { entry in
                    Link(destination: Self.referral(entry.credit.sourceUrl)) {
                        LabeledContent(entry.product) {
                            Text(entry.credit.photographer)
                        }
                    }
                    .accessibilityHint("Opens the photo on Unsplash")
                }
            } footer: {
                Link("Product photos from Unsplash", destination: Self.referral(URL(string: "https://unsplash.com")!))
            }
        }
        .overlay {
            if credits.isEmpty {
                ContentUnavailableView("No photos yet", systemImage: "photo",
                                       description: Text("Products show their category symbol until a photo is picked."))
            }
        }
        .navigationTitle("Photo Credits")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Unsplash asks apps to mark links back to it as referrals.
    static func referral(_ url: URL) -> URL {
        url.appending(queryItems: [URLQueryItem(name: "utm_source", value: "fakeshoppe"),
                                   URLQueryItem(name: "utm_medium", value: "referral")])
    }
}

#Preview {
    NavigationStack { PhotoCreditsView() }
}
