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
            // A plain VStack: with only a few sections there's little to gain from laziness, and a
            // LazyVStack left the Top Products row empty below the tall one-column category grid.
            VStack {
                HStack {
                    SideTitle(title: "Shop", size: 28)
                    SearchField()
                }
                BannerSlide()
                SectionHeader(title: "Categories") {
                    SideButton(title: "See All", size: 15, destination: "All categories")
                }
                CategoriesGrid()
                HStack {
                    SideTitle(title: "Top Products", size: 21)
                    Spacer()
                }
                ProductScroller(items: Catalog.topProducts)
                SectionHeader(title: "New Items") {
                    SideButton(title: "See All", size: 15, destination: "All new items")
                }
                ProductScroller(items: Catalog.newItems, cardWidth: 140)
                SectionHeader(title: "Flash Sale") {
                    CTimer(showIcon: true)
                }
                FlashSaleGrid()
                SectionHeader(title: "Most Popular") {
                    SideButton(title: "See All", size: 15, destination: "All popular items")
                }
                ProductScroller(items: Catalog.mostPopular)
                HStack(spacing: 5) {
                    SideTitle(title: "Just For You", size: 21)
                    Image(systemName: "star.fill").foregroundStyle(Color.brandPrimary)
                        .accessibilityHidden(true)
                    Spacer()
                }
                ProductScroller(items: Catalog.justForYou)
                
            }.padding(.bottom, 50)
        }
        .scrollIndicators(.hidden)
    }
}

/// A section title with a control on the right (See All, a timer). When both don't fit on
/// one line, as at large text sizes, the control moves under the title instead of the
/// title breaking mid-word.
private struct SectionHeader<Trailing: View>: View {
    let title: String
    @ViewBuilder let trailing: Trailing

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                SideTitle(title: title, size: 21).fixedSize()
                Spacer()
                trailing.fixedSize()
            }
            VStack(alignment: .leading, spacing: 0) {
                SideTitle(title: title, size: 21)
                trailing.padding(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct CategoriesGrid: View {
    @EnvironmentObject private var router: Router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Two tiles per row, or one at accessibility text sizes so category names aren't cut off.
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12), count: dynamicTypeSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(Catalog.categories.prefix(6), id: \.self) { category in
                let items = Catalog.items(in: category)
                Button {
                    router.search(for: category)
                } label: {
                    VStack(spacing: 6) {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
                            ForEach(items.prefix(4)) { item in
                                ProductImage(item: item, cornerRadius: 6)
                                    .aspectRatio(1, contentMode: .fit)
                            }
                        }
                        HStack {
                            Text(category).font(.raleway(17).bold())
                                .foregroundStyle(Color.primary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Spacer()
                            Text("\(items.count)").font(.raleway(12).bold())
                                .foregroundStyle(Color.primary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 2)
                                .background(RoundedRectangle(cornerRadius: 6).fill(Color.brandSecondary.opacity(0.5)))
                        }
                    }
                    .padding(6)
                    .background(RoundedRectangle(cornerRadius: 9).fill(Color.invertedPrimary).shadow(color: Color.neutralSubtle, radius: 10))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(category), \(items.count) items")
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Shows products in this category")
            }
        }
        .padding(.horizontal)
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
    @EnvironmentObject private var router: Router
    @State private var query = ""

    var body: some View {
        HStack {
            TextField("Search", text: $query).font(.raleway(16).weight(.medium))
                .padding(.vertical, 8)
                .padding(.horizontal, 15)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .onSubmit {
                    let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    router.search(for: trimmed)
                    query = ""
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
    ShopView().previewEnvironment()
}
