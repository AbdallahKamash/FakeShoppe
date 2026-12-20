//
//  ProfileView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authManager: AuthManager
    var body: some View {
        ScrollView {
            VStack {
                TopBar()
                HStack {
                    SideTitle(title: "Hello, " + firstName(authManager.currentProfile.name), size: 28)
                    Spacer()
                }
                AnnouncementBanner()
                HStack {
                    SideTitle(title: "Recently Viewed", size: 21)
                    Spacer()
                }
                RVScroller()
                HStack {
                    SideTitle(title: "My Orders", size: 21)
                    Spacer()
                }
                MyOrdersButtons()
            }
        }
    }
}

struct CapsuleText: View {
    let title: String
    var fill: Bool = false
    var notif: Bool = false
    var body: some View {
        Text(title).font(.raleway(16).weight(.medium)).foregroundStyle(fill ? Color.invertedPrimary : Color.brandPrimary).frame(minHeight: 35).padding(.horizontal, 20).background(fill ? Color.brandPrimary : Color.brandSecondary).clipShape(Capsule()).overlay(alignment: .topTrailing) {
            if notif {
                Circle().fill(Color.notif).stroke(Color.invertedPrimary, style: StrokeStyle(lineWidth: 2, lineJoin: .miter)).frame(width: 10, height: 10)
            }
        }
    }
}

struct CircleButton: View {
    let icon: String
    /// Spoken by VoiceOver, and used in the "coming soon" message.
    let label: String
    var action: (() -> Void)? = nil

    var body: some View {
        Button {
            if let action { action() } else { ToastManager.shared.showComingSoon(label) }
        } label: {
            Circle().frame(width: 35, height: 35).foregroundStyle(Color.neutralSubtle).overlay {
                Image(systemName: icon).font(.system(size: 15)).foregroundStyle(Color.brandPrimary)
            }
            // The circle stays 35 pt; the tappable area is 44 pt.
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// A CapsuleText that acts as a button (shows "coming soon" until its screen exists).
struct CapsuleButton: View {
    let title: String
    var fill: Bool = false
    var notif: Bool = false
    var action: (() -> Void)? = nil

    var body: some View {
        Button {
            if let action { action() } else { ToastManager.shared.showComingSoon(title) }
        } label: {
            CapsuleText(title: title, fill: fill, notif: notif)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(notif ? "New updates" : "")
    }
}

struct TopBar: View {
    var body: some View {
        HStack {
            PFP()
            CapsuleButton(title: "My Activity", fill: true)
            Spacer()
            CircleButton(icon: "barcode.viewfinder", label: "Scan barcode")
            CircleButton(icon: "line.3.horizontal", label: "Menu")
            CircleButton(icon: "gear", label: "Settings")
        }.padding(.horizontal)
    }
}

struct PFP: View {
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var router: Router
    @State private var isLoading: Bool = true
    var body: some View {
        Button {
            // Tapping the avatar signs out. Sign out before leaving, or the next
            // launch restores the session and goes straight back to the homepage.
            Task {
                await authManager.signOut()
                authManager.clearProfile()
                router.replaceWith(.start)
            }
        } label: {
            Group {
                if isLoading {
                    ProgressView().frame(width: 40, height: 40)
                } else {
                    if let img = authManager.profileImage {
                        Image(uiImage: img).resizable()
                            .foregroundStyle(Color.brandPrimary)
                            .frame(width: 40, height: 40).clipShape(Circle())
                        
                    } else {
                        Image("artist21").resizable()
                            .foregroundStyle(Color.brandPrimary)
                            .frame(width: 40, height: 40).clipShape(Circle())
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Sign out")
        .onAppear {
            Task {
                isLoading = true
                if authManager.currentProfile.image == nil {
                    _ = await authManager.fetchProfileImage(userId: authManager.currentProfile.id)
                }
                isLoading = false
            }
        }

    }
}

struct AnnouncementBanner: View {
    //--------------TODO: ADD TITLE AND SUB AS VARS
    var body: some View {
        Button {
            ToastManager.shared.showComingSoon("Announcements")
        } label: {
            content
        }
        .buttonStyle(.plain)
    }

    private var content: some View {
        VStack {
                Text("Announcement").font(.raleway(14).bold()).frame(maxWidth: .infinity, alignment: .leading)
            Spacer()
            HStack {
                Text("Lorem ipsum dolor sit amet, consectetur adipiscing elit. Maecenas hendrerit luctus libero ac vulputate.").font(.nunitoSans(10)).frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "arrow.forward.circle.fill").resizable().frame(width: 30, height: 30).foregroundStyle(Color.brandPrimary)
                    .accessibilityHidden(true)
            }
        }.padding(12).background(Color.neutralSubtle).clipShape(RoundedRectangle(cornerRadius: 10))
            .padding(.horizontal)
    }
}

struct RVScroller: View {
    /// Placeholder count until recently viewed items are tracked.
    var count: Int = 10

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack {
                ForEach(0..<count, id: \.self) { _ in
                    SmallItemCardView()
                }
            }
            .padding(.horizontal, 8)
        }.scrollIndicators(.hidden)
    }
}

struct SmallItemCardView: View {
    var body: some View {
        VStack {
            Text("Item 1")
        }.frame(width: 100, height: 120).background(Color.neutralSubtle).clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct SideTitle: View {
    let title: String
    let size: CGFloat
    
    var body: some View {
        Text(title)
            .font(.raleway(size).bold())
            .frame(alignment: .leading)
            .padding(.leading)
            .padding(.vertical)
    }
}

struct SideButton: View {
    let title: String
    let size: CGFloat
    /// What the button opens, e.g. "All categories"; used for VoiceOver and the "coming soon" message.
    var destination: String = ""
    var action: (() -> Void)? = nil
    
    var body: some View {
        Button {
            if let action { action() } else { ToastManager.shared.showComingSoon(destination.isEmpty ? title : destination) }
        } label: {
            HStack {
                Text(title)
                    .font(.raleway(size).bold())
                Image(systemName: "arrow.forward.circle.fill").resizable().frame(width: 30, height: 30).foregroundStyle(Color.brandPrimary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(destination.isEmpty ? title : "\(title), \(destination)")
        .padding(.trailing)
    }
}

struct CTimer: View {
    var showIcon = false
    /// When the sale ends. Defaults to the top of the next hour, so the demo sale
    /// always shows a running countdown that restarts every hour.
    var endDate: Date? = nil

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = Self.remaining(until: endDate ?? Self.nextHour(after: context.date), from: context.date)
            HStack(spacing: 10) {
                if showIcon {
                    Image(systemName: "stopwatch").font(Font.system(size: 20, weight: .bold, design: .default)).foregroundStyle(Color.brandPrimary)
                        .accessibilityHidden(true)
                }
                HStack(spacing: 2) {
                    digitBox(remaining.hours)
                    digitBox(remaining.minutes)
                    digitBox(remaining.seconds)
                }.foregroundStyle(Color.neutralSubtle).font(.nunitoSans(15).weight(.black))
            }
            .padding(.trailing)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Sale ends in \(remaining.hours) hours, \(remaining.minutes) minutes")
        }
    }

    private func digitBox(_ value: Int) -> some View {
        RoundedRectangle(cornerRadius: 7).frame(width: 30, height: 27).overlay {
            Text(String(format: "%02d", value))
                .monospacedDigit()
                .foregroundStyle(Color.primary)
        }
    }

    private static func nextHour(after date: Date) -> Date {
        let calendar = Calendar.current
        let startOfHour = calendar.dateInterval(of: .hour, for: date)?.start ?? date
        return calendar.date(byAdding: .hour, value: 1, to: startOfHour) ?? date
    }

    private static func remaining(until end: Date, from now: Date) -> (hours: Int, minutes: Int, seconds: Int) {
        let total = max(0, Int(end.timeIntervalSince(now).rounded(.down)))
        return (total / 3600, (total % 3600) / 60, total % 60)
    }
}

struct MyOrdersButtons: View {
    var body: some View {
        HStack {
            Spacer()
            CapsuleButton(title: "To Pay")
            Spacer()
            CapsuleButton(title: "To Receive", notif: true)
            Spacer()
            CapsuleButton(title: "To Review")
            Spacer()
        }.padding(.horizontal)
    }
}

#Preview {
    CTimer()
}
