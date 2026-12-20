//
//  VerifyEmailView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 8/12/2025.
//

import SwiftUI

struct VerifyEmailView: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var authManager: AuthManager
    
    @State private var isLoading: Bool = false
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
    
    var body: some View {
        Group {
            ZStack(alignment: .top) {
                BackgroundIslands(count: 3)
                VStack {
                    Spacer()
                    Group {
                        if let img = authManager.profileImage {
                            Image(uiImage: img).resizable().scaledToFill()
                                .foregroundStyle(Color.brandPrimary)
                                .frame(width: 105, height: 105).clipShape(Circle())
                            
                        } else {
                            Circle()
                                .foregroundStyle(.thinMaterial)
                                .frame(width: 105, height: 105).overlay{
                                    Image(systemName: "camera.fill").font(.system(size: 30))                                        .foregroundStyle(Color.primary)
                                }
                        }
                    }
                    
                    Text( "Verify Email")
                        .font(.raleway(21).weight(.bold))
                        .padding(.top, 10)
                    
                    Text("Please verify your email\nvia link sent to:")
                        .font(.nunitoSans(19).weight(.light))
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 20)
                    
                    
                    
                    VStack(spacing: 12) {
                        
                        Text(authManager.currentProfile.email).font(.nunitoSans(16).bold())
                    }
                    
                    
                    VStack(spacing: 16) {
                        if canResend {
                            LongButton(text: "Send Again") {
                                Task {
                                    do {
                                        isLoading = true
                                        try await authManager.sendEmailVerification()
                                        isLoading = false
                                        startResendTimer()
                                    } catch {
                                        isLoading = false
                                        ToastManager.shared.showToast(message: error.localizedDescription, type: .error)
                                    }
                                }
                            }
                        } else {
                            ProgressView("Resend available in \(remainingSeconds)s")
                                .progressViewStyle(CircularProgressViewStyle())
                        }
                        
                        LongButton(text: "Back to start", fill: false) {
                            router.replaceWith(.start)
                        }
                    }
                    .padding(.horizontal)
                }
                if isLoading {
                    ProgressInWorkView(val: isLoading)
                }
            }
        }
        .onAppear {
            if resendDeadline == nil {
                startResendTimer()
            }
        }
        .task(id: resendDeadline) {
            await runResendCountdown()
        }
    }
}

#Preview {
    VerifyEmailView().previewEnvironment()
}
