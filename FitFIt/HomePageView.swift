//
//  HomePageView.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import SwiftUI

struct HomePageView: View {
    @EnvironmentObject var authManager: AuthManager
    var body: some View {
        ScrollView {
            VStack {
                TopBar()
                SideTitle(title: "Hello, " + firstName(authManager.currentProfile.name), size: 28)
                AnnouncementBanner()
                SideTitle(title: "Recently Viewed", size: 21)
                RVScroller()
                SideTitle(title: "My Orders", size: 21)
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
        Text(title).font(.raleway(16).weight(.medium)).foregroundStyle(fill ? Color.invertedPrimary : Color.apb).frame(height: 35).padding(.horizontal, 20).background(fill ? Color.apb : Color.asb).clipShape(Capsule()).overlay(alignment: .topTrailing) {
            if notif {
                Circle().fill(Color.notif).stroke(Color.invertedPrimary, style: StrokeStyle(lineWidth: 2, lineJoin: .miter)).frame(width: 10, height: 10)
            }
        }
    }
}

struct CircleButton: View {
    let icon: String
    var body: some View {
        Circle().frame(width: 35, height: 35).foregroundStyle(Color.asg).overlay {
            Image(systemName: icon).font(.system(size: 15)).foregroundStyle(Color.apb)
        }
    }
}

struct TopBar: View {
    var body: some View {
        HStack {
            PFP()
            CapsuleText(title: "My Activity", fill: true)
            Spacer()
            CircleButton(icon: "barcode.viewfinder")
            CircleButton(icon: "line.3.horizontal")
            CircleButton(icon: "gear")
        }.padding(.horizontal)
    }
}

struct PFP: View {
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var router: Router
    @State private var isLoading: Bool = true
    var body: some View {
        Group {
            if isLoading {
                ProgressView().frame(width: 40, height: 40)
            } else {
                if let img = base64StringToImage(authManager.currentProfile.image) {
                    Image(uiImage: img).resizable()
                        .foregroundStyle(Color.apb)
                        .frame(width: 40, height: 40).clipShape(Circle())
                    
                } else {
                    Image("artist21").resizable()
                        .foregroundStyle(Color.apb)
                        .frame(width: 40, height: 40).clipShape(Circle())
                }
            }
        }.onTapGesture {
            Task {
                await authManager.signOut()
                authManager.clearProfile()
                router.push(.start)
            }
        }.onAppear {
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
        VStack {
                Text("Announcement").font(.raleway(14).bold()).frame(maxWidth: .infinity, alignment: .leading)
            Spacer()
            HStack {
                Text("Lorem ipsum dolor sit amet, consectetur adipiscing elit. Maecenas hendrerit luctus libero ac vulputate.").font(.nunitoSans(10)).frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "arrow.forward.circle.fill").resizable().frame(width: 30, height: 30).foregroundStyle(Color.apb)
            }
        }.padding(12).background(Color.asg).clipShape(RoundedRectangle(cornerRadius: 10))
            .padding(.horizontal)
    }
}

struct RVScroller: View {
    var body: some View {
        ScrollView(.horizontal) {
            HStack {
                Spacer()
                SmallItemCardView()
                SmallItemCardView()
                SmallItemCardView()
                SmallItemCardView()
                SmallItemCardView()
                SmallItemCardView()
                SmallItemCardView()
                SmallItemCardView()
                SmallItemCardView()
                SmallItemCardView()
                Spacer()
            }
        }.scrollIndicators(.hidden)
    }
}

struct SmallItemCardView: View {
    var body: some View {
        VStack {
            Text("Item 1")
        }.frame(width: 100, height: 120).background(Color.asg).clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct SideTitle: View {
    let title: String
    let size: CGFloat
    
    var body: some View {
        Text(title)
            .font(.raleway(size).bold())
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
    }
}

struct MyOrdersButtons: View {
    var body: some View {
        HStack {
            Spacer()
            CapsuleText(title: "To Pay")
            Spacer()
            CapsuleText(title: "To Recieve", notif: true)
            Spacer()
            CapsuleText(title: "To Review")
            Spacer()
        }.padding(.horizontal)
    }
}
