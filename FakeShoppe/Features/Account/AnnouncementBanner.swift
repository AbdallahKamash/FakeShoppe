//
//  AnnouncementBanner.swift
//  FakeShoppe
//

import SwiftUI

struct AnnouncementBanner: View {
    @Environment(\.toast) private var toast
    //--------------TODO: ADD TITLE AND SUB AS VARS
    var body: some View {
        Button {
            toast.comingSoon("Announcements")
        } label: {
            content
        }
        .buttonStyle(.plain)
    }

    private var content: some View {
        VStack {
                Text("Announcement").font(.footnote.weight(.semibold)).frame(maxWidth: .infinity, alignment: .leading)
            Spacer()
            HStack {
                Text("Lorem ipsum dolor sit amet, consectetur adipiscing elit. Maecenas hendrerit luctus libero ac vulputate.").font(.caption2).frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "arrow.forward.circle.fill").font(.title).foregroundStyle(Color.brand)
                    .accessibilityHidden(true)
            }
        }.padding(12).background(Color.surfaceSunken).clipShape(RoundedRectangle(Radius.md))
            .padding(.horizontal)
    }
}
