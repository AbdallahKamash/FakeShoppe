//
//  ShopView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 10/12/2025.
//

import SwiftUI
import Combine

struct ShopView: View {
    var body: some View {
        ScrollView {
            LazyVStack {
                HStack {
                    SideTitle(title: "Shop", size: 28)
                    SearchField()
                }
                BannerSlide()
                HStack {
                    SideTitle(title: "Categories", size: 21)
                    Spacer()
                    SideButton(title: "See All", size: 15, destination: "All categories")
                }
                CategoriesGrid()
                HStack {
                    SideTitle(title: "Top Products", size: 21)
                    Spacer()
                }
                RVScroller()
                HStack {
                    SideTitle(title: "New Items", size: 21)
                    Spacer()
                    SideButton(title: "See All", size: 15, destination: "All new items")
                }
                NamePriceHScroller()
                HStack {
                    SideTitle(title: "Flash Sale", size: 21)
                    Spacer()
                    CTimer(showIcon: true)
                }
                FlashSaleGird()
                HStack {
                    SideTitle(title: "Most Popular", size: 21)
                    Spacer()
                    SideButton(title: "See All", size: 15, destination: "All popular items")
                }
                RVScroller()
                HStack(spacing: 5) {
                    SideTitle(title: "Just For You", size: 21)
                    Image(systemName: "star.fill").foregroundStyle(Color.brandPrimary)
                    Spacer()
                }
                RVScroller()
                
            }.padding(.bottom, 50)
        }
        .scrollIndicators(.hidden)
    }
}

struct CategoriesGrid: View {
    var body: some View {
        VStack {
            ForEach(0..<3) { i in
                HStack {
                    ForEach(0..<2) { j in
                        RoundedRectangle(cornerRadius: 9).frame(height: 192).foregroundStyle(Color.invertedPrimary).shadow(color: Color.neutralSubtle, radius: 10)
                            .overlay {
                                VStack(spacing: 6) {
                                    HStack(spacing: 6) {
                                        RoundedRectangle(cornerRadius: 6)
                                        RoundedRectangle(cornerRadius: 6)
                                    }.foregroundStyle(Color.neutralStrong)
                                    HStack(spacing: 6) {
                                        RoundedRectangle(cornerRadius: 6)
                                        RoundedRectangle(cornerRadius: 6)
                                    }.foregroundStyle(Color.neutralStrong)
                                    HStack {
                                        Text("Clothing").font(.raleway(17).bold())
                                        Spacer()
                                        Text("109").font(.raleway(12).bold()).padding(.horizontal, 10).background(
                                            RoundedRectangle(cornerRadius: 6).frame(height: 20).foregroundStyle(Color.brandSecondary.opacity(0.5))
                                        )
                                    }.padding(0)
                                }.padding(6)
                            }
                    }
                }
            }
        }.padding(.horizontal)
    }
}

struct BannerSlide: View {
    @State private var currentIndex: Int = 0
    @State private var showPrevious: Bool = false
    /// True while a finger is on the banner; auto-advance pauses until it lifts.
    @GestureState private var isDragging: Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Slides in from the side, or crossfades when Reduce Motion is on.
    private var slideTransition: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(
            insertion: .move(edge: showPrevious ? .leading : .trailing),
            removal: .move(edge: showPrevious ? .trailing : .leading)
        )
    }
    
    var body: some View {
        VStack {
            ZStack {
                ForEach(0..<5) { i in
                    if i == currentIndex {
                        RoundedRectangle(cornerRadius: 20)
                            .transition(slideTransition).padding(.horizontal).frame(maxWidth: .infinity).frame(height: 130).foregroundStyle(Color.neutralStrong).overlay {
                                Text(i.description)
                            }
                    }
                }
            }
            // Restarts whenever the slide changes (auto, swipe or dot tap) or a drag
            // starts/ends, so each slide gets a full 3 seconds and dragging pauses it.
            // With Reduce Motion on, slides only change when the user swipes or taps a dot.
            .task(id: AutoAdvanceKey(index: currentIndex, isDragging: isDragging, reduceMotion: reduceMotion)) {
                guard !isDragging, !reduceMotion else { return }
                try? await Task.sleep(for: .seconds(3))
                guard !Task.isCancelled else { return }
                showPrevious = false
                withAnimation(.snappy) {
                    currentIndex = (currentIndex + 1) % 5
                }
            }
            .gesture(
                DragGesture()
                    .updating($isDragging) { _, state, _ in
                        state = true
                    }
                    .onEnded { v in
                        let threshold = 100.0
                        if v.translation.width > threshold {
                            showPrevious = true
                            withAnimation(.snappy) {
                                currentIndex = (currentIndex - 1 + 5) % 5
                            }
                        }
                        if v.translation.width < -threshold {
                            showPrevious = false
                            withAnimation(.bouncy) {
                                currentIndex = (currentIndex + 1) % 5
                            }
                        }
                    }
            )
            
            HStack(spacing: 0) {
                ForEach(0..<5) { i in
                    Button {
                        withAnimation(.bouncy) {
                            currentIndex = i
                        }
                    } label: {
                        Capsule().frame(width: i == currentIndex ? 40 : 10, height: 10).foregroundStyle(i == currentIndex ? Color.brandPrimary : Color.brandSecondary)
                            // The dot stays small; the tappable area is 44 pt high.
                            .frame(minWidth: 28, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Slide \(i + 1) of 5")
                    .accessibilityAddTraits(i == currentIndex ? .isSelected : [])
                    .transition(.scale)
                }
            }
        }
    }
}

private struct AutoAdvanceKey: Equatable {
    let index: Int
    let isDragging: Bool
    let reduceMotion: Bool
}

struct SearchField: View {
    @State private var query = ""

    var body: some View {
        HStack {
            TextField("Search", text: $query).font(.raleway(16).weight(.medium))
                .padding(.vertical, 8)
                .padding(.horizontal, 15)
                .submitLabel(.search)
                .onSubmit {
                    ToastManager.shared.showComingSoon("Search")
                }
            
            Button {
                ToastManager.shared.showComingSoon("Search by photo")
            } label: {
                Image(systemName: "camera")
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Search by photo")
            .padding(.trailing, 2)
        }
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.neutralSubtle)
        )
        .frame(maxWidth: .infinity)
        .padding(.trailing)
    }
}

#Preview {
    ShopView()
}
