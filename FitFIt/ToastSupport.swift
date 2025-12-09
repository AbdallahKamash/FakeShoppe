//
//  ToastSupport.swift
//  FitFIt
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
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color.primary.opacity(0.1), radius: 10, x: 0, y: 5)
    }
}

struct GlobalToastModifier: ViewModifier {
    @ObservedObject var manager = ToastManager.shared

    private var customSlide: AnyTransition {
        let insertion = AnyTransition.move(edge: .top)
            .combined(with: .opacity)
        let removal = AnyTransition.move(edge: .bottom)
            .combined(with: .opacity)
        
        return AnyTransition.asymmetric(insertion: insertion, removal: removal)
    }
    
    func body(content: Content) -> some View {
        content
            .overlay(
                Group {
                    if let toast = manager.currentToast {
                        VStack {
                            CustomToastView(data: toast)
                                .transition(customSlide)
                                
                            Spacer()
                        }
                        .padding(.top, 0)
                    }
                }
                .animation(.spring(), value: manager.currentToast?.id)
            )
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
