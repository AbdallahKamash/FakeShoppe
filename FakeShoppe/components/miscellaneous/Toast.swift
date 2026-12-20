//
//  Toast.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 8/12/2025.
//

import SwiftUI
import Combine

enum ToastType {
    case success
    case error
    case info

    var iconName: String {
        switch self {
        case .success: return "checkmark.circle.fill"
        case .error: return "xmark.octagon.fill"
        case .info: return "info.circle.fill"
        }
    }

    var tintColor: Color {
        switch self {
        case .success: return .green
        case .error: return .red
        case .info: return .blue
        }
    }
}

struct ToastData: Identifiable {
    let id = UUID()
    let message: String
    let type: ToastType
    let duration: Double = 3.0
}

@MainActor
final class ToastManager: ObservableObject {
    static let shared = ToastManager()
    
    @Published var currentToast: ToastData? = nil
    private var dismissWorkItem: DispatchWorkItem?

    private init() {}

    func showToast(message: String, type: ToastType) {
        dismissWorkItem?.cancel()

        withAnimation(.spring()) {
            currentToast = ToastData(message: message, type: type)
        }
        
        let workItem = DispatchWorkItem { [weak self] in
            withAnimation(.easeInOut) {
                self?.currentToast = nil
            }
        }
        self.dismissWorkItem = workItem
        let duration = currentToast?.duration ?? 3.0
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: workItem)
    }
}

struct CustomToastView: View {
    let data: ToastData

    var body: some View {
        HStack(alignment: .center, spacing: 15) {
            Image(systemName: data.type.iconName)
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
                .foregroundColor(data.type.tintColor)
            
            Text(data.message)
                .font(.nunitoSans(15))
                .multilineTextAlignment(.leading)
                .foregroundColor(.primary)
                .lineLimit(nil)
            
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular.tint(Color.asb.opacity(0.1)), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color.primary.opacity(0.1), radius: 10, x: 0, y: 5)
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct GlobalToastModifier: ViewModifier {
    @ObservedObject var manager = ToastManager.shared
    @State private var dragOffset: CGSize = .zero

    private var customSlide: AnyTransition {
        let insertion = AnyTransition.move(edge: .top)
            .combined(with: .opacity)
        let removal = AnyTransition.move(edge: .top)
            .combined(with: .opacity)
        
        return AnyTransition.asymmetric(insertion: insertion, removal: removal)
    }
    
    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                ZStack {
                    if let toast = manager.currentToast {
                        CustomToastView(data: toast)
                            .offset(y: dragOffset.height)
                            .gesture(
                                DragGesture()
                                    .onChanged { value in
                                        // Only allow upward dragging
                                        if value.translation.height < 0 {
                                            dragOffset = value.translation
                                        }
                                    }
                                    .onEnded { value in
                                        let dismissThreshold: CGFloat = -60
                                        if value.translation.height < dismissThreshold {
                                            withAnimation(.easeInOut) {
                                                manager.currentToast = nil
                                            }
                                        }
                                        dragOffset = .zero
                                    }
                            )
                            .transition(customSlide)
                            .padding(.top, 20)
                            .padding(.horizontal, 8)
                    }
                }
                .animation(.spring(), value: manager.currentToast?.id)
                
            }
    }
}

extension View {
    func addGlobalToastSupport() -> some View {
        self.modifier(GlobalToastModifier())
    }
}

#Preview {
    ZStack {
        BackgroundIslands(count: 10)
        
        VStack {
            Button("HEE") {
                ToastManager.shared.showToast(
                    message: "This is a new, stylish, full-width notification with a Liquid Glass background and leading text alignment.",
                    type: .info
                )
            }
        }
        
    }
    .addGlobalToastSupport()
    .onAppear {
        ToastManager.shared.showToast(
            message: "This is a new, stylish, full-width notification with a Liquid Glass background and leading text alignment.",
            type: .info
        )
    }
}
