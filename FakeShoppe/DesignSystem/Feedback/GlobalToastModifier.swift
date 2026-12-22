//
//  GlobalToastModifier.swift
//  FakeShoppe
//

import SwiftUI

struct GlobalToastModifier: ViewModifier {
    let manager: ToastManager
    @State private var dragOffset: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .environment(\.toast, ShowToastAction(manager: manager))
            .overlay(alignment: .top) {
                if let toast = manager.currentToast {
                    ToastView(data: toast, onAction: manager.performAction)
                        .offset(y: min(dragOffset, 0))
                        .gesture(
                            DragGesture()
                                .onChanged { dragOffset = $0.translation.height }
                                .onEnded { value in
                                    if value.translation.height < -60 {
                                        manager.dismissCurrent()
                                    } else {
                                        withMotion(.quick) { dragOffset = 0 }
                                    }
                                }
                        )
                        .accessibilityAction(named: "Dismiss") { manager.dismissCurrent() }
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                        .padding(.top, Spacing.sm)
                        .padding(.horizontal, Spacing.sm)
                        .onAppear { dragOffset = 0 }
                        .id(toast.id)
                }
            }
    }
}
