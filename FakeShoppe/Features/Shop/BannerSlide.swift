//
//  BannerSlide.swift
//  FakeShoppe
//

import SwiftUI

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
                        RoundedRectangle(Radius.xl)
                            .transition(slideTransition).padding(.horizontal).frame(maxWidth: .infinity).frame(height: 130).foregroundStyle(Color.textSecondary).overlay {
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
                withMotion(.quick) {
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
                            withMotion(.quick) {
                                currentIndex = (currentIndex - 1 + 5) % 5
                            }
                        }
                        if v.translation.width < -threshold {
                            showPrevious = false
                            withMotion(.quick) {
                                currentIndex = (currentIndex + 1) % 5
                            }
                        }
                    }
            )
            
            HStack(spacing: 0) {
                ForEach(0..<5) { i in
                    Button {
                        withMotion(.quick) {
                            currentIndex = i
                        }
                    } label: {
                        Capsule().frame(width: i == currentIndex ? 40 : 10, height: 10).foregroundStyle(i == currentIndex ? Color.brand : Color.brandSoft)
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
