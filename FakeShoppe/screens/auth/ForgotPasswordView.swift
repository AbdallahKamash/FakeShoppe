//
//  ForgotPasswordView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 4/12/2025.
//


import SwiftUI

enum RecoveryMethod {
    case sms
    case email
}

struct ForgotPasswordView: View {
    /// The account to send the recovery link to.
    let email: String
    @State private var selectedMethod: RecoveryMethod = .email
    @State var currentPage: Int? = 0
    @EnvironmentObject var router: Router
    @EnvironmentObject var authManager: AuthManager
    
    @State private var isLoading = false
    
    @State private var canResend: Bool = false
    @State private var remainingSeconds: Int = 120
    /// When "Send Again" becomes available. A deadline (rather than a counter)
    /// keeps the countdown right after backgrounding or leaving the screen.
    @State private var resendDeadline: Date?
    
    private func startResendTimer() {
        canResend = false
        remainingSeconds = 120
        resendDeadline = .now.addingTimeInterval(120)
    }
    
    /// Ticks the countdown. Run from `.task(id: resendDeadline)`, so starting a new
    /// countdown cancels the old loop, and leaving the screen cancels it too.
    private func runResendCountdown() async {
        guard let deadline = resendDeadline else { return }
        while !Task.isCancelled {
            let remaining = Int(deadline.timeIntervalSinceNow.rounded(.up))
            if remaining <= 0 {
                remainingSeconds = 0
                canResend = true
                return
            }
            remainingSeconds = remaining
            try? await Task.sleep(for: .seconds(1))
        }
    }
    
    let tabText:[String] = ["How would you like to\nreset your password?", "We sent you a recovery link\nto your email:"]
    
    var body: some View {
        GeometryReader { gm in
            ZStack(alignment: .top) {
                BackgroundIslands(count: 3)
                VStack {
                    Spacer()
                    Group {
                        if let img = authManager.profileImage {
                            Image(uiImage: img).resizable().scaledToFill()
                                .foregroundStyle(Color.brand)
                                .frame(width: 105, height: 105).clipShape(Circle())
                            
                        } else {
                            Circle()
                                .foregroundStyle(.thinMaterial)
                                .frame(width: 105, height: 105).overlay{
                                    Image(systemName: "camera.fill").font(.system(size: 30))
                                        .foregroundStyle(Color.primary)
                                }
                        }
                    }
                    
                    Text( "Password Recovery")
                        .font(.raleway(21).weight(.bold))
                        .padding(.top, 10)
                    
                    Text(tabText[min(currentPage ?? 0, tabText.count - 1)])
                        .font(.nunitoSans(19).weight(.light))
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 20)
                    ScrollView(.horizontal) {
                        HStack(spacing: 0) {
                            VStack(alignment: .center) {
                                VStack(spacing: 12) {
                                    // SMS recovery isn't available yet; shown disabled and labelled so.
                                    RadioCapsule(
                                        text: "SMS · Coming soon",
                                        isSelected: false,
                                        onTap: {}
                                    )
                                    .disabled(true)
                                    .opacity(0.5)
                                    
                                    RadioCapsule(
                                        text: "Email",
                                        isSelected: selectedMethod == .email,
                                        onTap: { selectedMethod = .email }
                                    )
                                }
                            }
                            .frame(width: gm.size.width)
                            .id(0)
                            
                            VStack(spacing: 12) {
                                
                                Text(email).font(.nunitoSans(16).bold())
                            }
                            .frame(width: gm.size.width)
                            .id(1)
                            
                        }.scrollTargetLayout()
                            .frame(height: 150)
                    }.scrollIndicators(.never)
                        .scrollTargetBehavior(.paging)
                        .scrollDisabled(true)
                        .scrollPosition(id: $currentPage, anchor: .center)
                    VStack(spacing: 16) {
                        if currentPage == 1 {
                            if canResend {
                                Button("Send Again") {
                                    Task {
                                        do {
                                            isLoading = true
                                            try await authManager.sendPasswordRecoveryEmail(email: email)
                                            isLoading = false
                                            startResendTimer()
                                        } catch {
                                            isLoading = false
                                            ToastManager.shared.showToast(message: error.localizedDescription, type: .error)
                                        }
                                    }
                                }
                                .buttonStyle(.primary)
                            } else {
                                ProgressView("Resend available in \(remainingSeconds)s")
                                    .progressViewStyle(CircularProgressViewStyle())
                            }
                        } else {
                            Button("Next") {
                                Task {
                                    do {
                                        isLoading = true
                                        try await authManager.sendPasswordRecoveryEmail(email: email)
                                        withMotion(.quick) {
                                            currentPage = 1
                                        }
                                        isLoading = false
                                        startResendTimer()
                                    } catch {
                                        isLoading = false
                                        ToastManager.shared.showToast(message: error.localizedDescription, type: .error)
                                    }
                                }
                            }
                            .buttonStyle(.primary)
                        }

                        Button(currentPage == 0 ? "Cancel" : "Back to start") {
                            if currentPage == 0 {
                                // Cancel: back to the password screen this was pushed from.
                                router.pop()
                            } else {
                                router.replaceWith(.start)
                            }
                        }
                        .buttonStyle(.tertiary)
                    }
                    .padding(.horizontal)
                }
                if isLoading {
                    ProgressInWorkView(val: isLoading)
                }
            }
        }
            .task(id: resendDeadline) {
                await runResendCountdown()
            }
    }
}
